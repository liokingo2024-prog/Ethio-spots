-- Run on a disposable Supabase database after applying the migrations.
-- All changes are rolled back. This test never prints the secret.
begin;
do $$
begin
  if exists (select 1 from vault.secrets where name = 'ethio_ai_key') then
    raise exception 'Use a clean local test database';
  end if;
  if exists (
    select from (values ('anon'), ('authenticated')) as roles(role_name)
    where has_table_privilege(role_name,'public.ethio_ai_settings','SELECT,INSERT,UPDATE,DELETE')
       or has_function_privilege(role_name,'public.ethio_ai_config()', 'EXECUTE')
  ) then
    raise exception 'Client access to AI settings';
  end if;
  if not has_function_privilege('service_role','public.ethio_ai_config()', 'EXECUTE') then
    raise exception 'Edge function cannot retrieve settings';
  end if;
  update public.ethio_ai_settings set enabled = true, model = 'test-model' where id = 1;
  if public.ethio_ai_config() is not null then raise exception 'Missing secret'; end if;
  perform vault.create_secret('fake-provider-value','ethio_ai_key');
end;
$$;
set local role service_role;
do $$
begin
  if public.ethio_ai_config() is distinct from
    '{"base_url":"https://api.openai.com/v1","model":"test-model","api_key":"fake-provider-value"}'::jsonb then
    raise exception 'Wrong provider configuration';
  end if;
end;
$$;
reset role;
update public.ethio_ai_settings set enabled = false;
do $$
begin
  if public.ethio_ai_config() is not null then raise exception 'Disabled configuration was returned'; end if;
end;
$$;
rollback;
