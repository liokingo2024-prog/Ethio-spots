-- Only the authenticated user's counter can be incremented. Never store prompts or keys.
create table public.ethio_ai_usage (
  user_id uuid primary key references auth.users(id) on delete cascade,
  usage_day date not null,
  calls integer not null
);
alter table public.ethio_ai_usage enable row level security;
revoke all on public.ethio_ai_usage from public, anon, authenticated;

create function public.ethio_claim_ai_call() returns boolean
language plpgsql security definer set search_path = '' as $$
declare
  today date := (now() at time zone 'utc')::date;
begin
  if auth.uid() is null then return false; end if;
  insert into public.ethio_ai_usage as usage (user_id,usage_day,calls)
  values (auth.uid(),today,1)
  on conflict (user_id) do update
    set usage_day=today, calls=case when usage.usage_day=today then usage.calls+1 else 1 end
    where usage.usage_day<>today or usage.calls<60;
  return found;
end;
$$;
revoke all on function public.ethio_claim_ai_call() from public, anon;
grant execute on function public.ethio_claim_ai_call() to authenticated;
