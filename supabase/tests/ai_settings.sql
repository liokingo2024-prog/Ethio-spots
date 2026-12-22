-- Run only on a clean, disposable Supabase database. No keys are printed.
begin;
do $$
begin
  if exists (select from vault.secrets where name like 'ethio_ai_key%') then
    raise exception 'Use a clean local test database';
  end if;
  if exists (
    select from (values ('anon'), ('authenticated')) as roles(role_name)
    where has_table_privilege(role_name,'public.ethio_ai_settings','SELECT,INSERT,UPDATE,DELETE')
       or has_function_privilege(role_name,'public.ethio_ai_config(text)', 'EXECUTE')
  ) then
    raise exception 'Client access to AI settings';
  end if;
  if to_regprocedure('public.ethio_ai_config()') is not null then
    raise exception 'Legacy configuration RPC still exposed';
  end if;
  update public.ethio_ai_settings set enabled = true, model = 'test-model' where id = 1;
  if public.ethio_ai_config('shop') <> '[]'::jsonb then raise exception 'Missing secret'; end if;
  perform vault.create_secret('fake-provider-value','ethio_ai_key');
  perform vault.create_secret('fake-second-value','ethio_ai_key_b');
  begin
    insert into public.ethio_ai_settings (secret_name) values ('other_private_secret');
    raise exception 'Unexpected Vault reference allowed';
  exception when check_violation then null;
  end;
  begin
    insert into public.ethio_ai_settings (provider) values ('gemini');
    raise exception 'Unexpected default secret';
  exception when not_null_violation then null;
  end;
end;
$$;
insert into public.ethio_ai_settings (provider,secret_name,task,priority,model,enabled) values
  ('gemini','ethio_ai_key_b','draft',200,'gemini-test',true),
  ('openai','ethio_ai_key_missing','draft',1,'missing',true),
  ('anthropic','ethio_ai_key_b','owner',10,'owner-model',true),
  ('openai','ethio_ai_key','draft',2,'disabled',false),
  ('openai','ethio_ai_key','draft',50,'primary',true),
  ('openai','ethio_ai_key','draft',50,'backup',true);
set local role service_role;
do $$
declare
  routes jsonb := public.ethio_ai_config('draft');
begin
  if public.ethio_ai_config('shop') is distinct from
    '[{"provider":"openai","base_url":"https://api.openai.com/v1","model":"test-model","api_key":"fake-provider-value"}]'::jsonb then
    raise exception 'Default configuration was lost';
  end if;
  if jsonb_array_length(routes) <> 3 or routes->0->>'model' <> 'primary'
      or routes->1->>'model' <> 'backup' or routes->2->>'model' <> 'gemini-test'
      or routes->2->>'api_key' <> 'fake-second-value' then
    raise exception 'Incorrect ordering, task or Vault key';
  end if;
  if public.ethio_ai_config('owner')->0->>'provider' <> 'anthropic'
      or public.ethio_ai_config('owner')->1->>'model' <> 'test-model'
      or public.ethio_ai_config('invalid') <> '[]'::jsonb then
    raise exception 'Task filtering failed';
  end if;
end;
$$;
reset role;
update public.ethio_ai_settings set enabled = false;
do $$
begin
  if public.ethio_ai_config('draft') <> '[]'::jsonb then raise exception 'Disabled route returned'; end if;
end;
$$;
rollback;
