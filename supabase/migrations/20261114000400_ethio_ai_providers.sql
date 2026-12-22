-- Requires the directory and quota migrations. Safe to run with or without
-- the original single-provider settings. Existing row 1 keeps its Vault key.
begin;
create extension if not exists supabase_vault;
create table if not exists public.ethio_ai_settings (
  id integer primary key,
  enabled boolean not null default false,
  base_url text not null default 'https://api.openai.com/v1'
    check (base_url ~ '^https://[^[:space:]?#@]+$' and length(base_url) <= 2048),
  model text not null default 'gpt-4o-mini'
    check (length(btrim(model)) between 1 and 512)
);
alter table public.ethio_ai_settings enable row level security;
revoke all on public.ethio_ai_settings from public, anon, authenticated, service_role;

alter table public.ethio_ai_settings
  drop constraint if exists ethio_ai_settings_id_check,
  alter column id drop default,
  add column if not exists provider text not null default 'openai'
    check (provider in ('openai', 'gemini', 'anthropic')),
  add column if not exists secret_name text not null default 'ethio_ai_key'
    check (secret_name ~ '^ethio_ai_key(_[a-zA-Z0-9_-]+)?$'),
  add column if not exists task text not null default 'all'
    check (task in ('all', 'explore', 'shop', 'owner', 'draft')),
  add column if not exists priority integer not null default 100
    check (priority >= 0);

-- Always require an explicit Vault reference when adding another endpoint.
alter table public.ethio_ai_settings alter column secret_name drop default;
create sequence if not exists public.ethio_ai_settings_id_seq
  start with 2 owned by public.ethio_ai_settings.id;
revoke all on sequence public.ethio_ai_settings_id_seq from public, anon, authenticated;
alter table public.ethio_ai_settings alter column id
  set default nextval('public.ethio_ai_settings_id_seq'::regclass);
insert into public.ethio_ai_settings (id, secret_name)
  select 1, 'ethio_ai_key' where not exists (select from public.ethio_ai_settings);

-- The old function cannot safely select a provider from multiple rows.
drop function if exists public.ethio_ai_config();
create or replace function public.ethio_ai_config(p_task text) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'provider', route.provider,
    'base_url', route.base_url,
    'model', btrim(route.model),
    'api_key', v.decrypted_secret
  ) order by route.specific desc, route.priority, route.id), '[]'::jsonb)
  from (
    select s.*, s.task = p_task as specific
    from public.ethio_ai_settings s
    join vault.secrets k on k.name = s.secret_name
    where p_task in ('explore', 'shop', 'owner', 'draft')
      and s.enabled and s.task in ('all', p_task)
      and s.secret_name ~ '^ethio_ai_key(_[a-zA-Z0-9_-]+)?$'
    order by specific desc, s.priority, s.id
    limit 3
  ) route
  join vault.decrypted_secrets v on v.name = route.secret_name;
$$;
revoke all on function public.ethio_ai_config(text) from public, anon, authenticated;
grant execute on function public.ethio_ai_config(text) to service_role;
commit;
