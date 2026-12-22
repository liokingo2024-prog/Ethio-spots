-- Run as the project owner. Store the provider key in Supabase Vault under
-- ethio_ai_key. Never put the key in this migration or the settings row.
begin;
create extension if not exists supabase_vault;

create table if not exists public.ethio_ai_settings (
  id integer primary key default 1 check (id = 1),
  enabled boolean not null default false,
  base_url text not null default 'https://api.openai.com/v1'
    check (base_url ~ '^https://[^[:space:]?#@]+$' and length(base_url) <= 2048),
  model text not null default 'gpt-4o-mini'
    check (length(btrim(model)) between 1 and 512)
);
alter table public.ethio_ai_settings enable row level security;
revoke all on public.ethio_ai_settings from public, anon, authenticated, service_role;
insert into public.ethio_ai_settings (id) values (1) on conflict (id) do nothing;

-- Only the Edge Function's backend role can call this RPC. A fixed secret
-- name prevents callers from using this function to read other Vault entries.
create or replace function public.ethio_ai_config() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'base_url', s.base_url,
    'model', btrim(s.model),
    'api_key', v.decrypted_secret
  )
  from public.ethio_ai_settings s
  join vault.decrypted_secrets v on v.name = 'ethio_ai_key'
  where s.id = 1 and s.enabled;
$$;
revoke all on function public.ethio_ai_config() from public, anon, authenticated;
grant execute on function public.ethio_ai_config() to service_role;
commit;
