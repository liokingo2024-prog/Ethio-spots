-- Stream new talks and messages to subscribed clients in real time. Row-level
-- security filters every row per authenticated user before delivery.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'ethio_talks'
  ) then
    alter publication supabase_realtime add table public.ethio_talks;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'ethio_talk_messages'
  ) then
    alter publication supabase_realtime add table public.ethio_talk_messages;
  end if;
end $$;
