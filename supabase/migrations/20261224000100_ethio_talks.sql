-- Customer conversations with listings. Only the customer and the listing owner can read or write a talk.
create table public.ethio_talks (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.ethio_listings(id) on delete cascade,
  customer_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  listing_name text not null default '' check (length(listing_name) <= 160),
  customer_name text not null default '' check (length(customer_name) <= 120),
  created_at timestamptz not null default now(),
  unique (listing_id, customer_id)
);
create index ethio_talk_customer on public.ethio_talks(customer_id);
create index ethio_talk_listing on public.ethio_talks(listing_id);

create table public.ethio_talk_messages (
  id uuid primary key default gen_random_uuid(),
  talk_id uuid not null references public.ethio_talks(id) on delete cascade,
  sender_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  body text not null check (length(trim(body)) between 1 and 2000),
  created_at timestamptz not null default now()
);
create index ethio_talk_message_thread on public.ethio_talk_messages(talk_id, created_at, id);

alter table public.ethio_talks enable row level security;
alter table public.ethio_talk_messages enable row level security;

revoke all on public.ethio_talks, public.ethio_talk_messages from public, anon, authenticated;
grant select, insert on public.ethio_talks, public.ethio_talk_messages to authenticated;

create function public.ethio_talk_member(target uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.ethio_talks t
    join public.ethio_listings l on l.id = t.listing_id
    where t.id = target and auth.uid() is not null
      and (t.customer_id = auth.uid() or l.owner_id = auth.uid())
  );
$$;
revoke all on function public.ethio_talk_member(uuid) from public, anon;
grant execute on function public.ethio_talk_member(uuid) to authenticated;

create policy visible_talks on public.ethio_talks for select to authenticated
  using (customer_id = (select auth.uid()) or exists (
    select 1 from public.ethio_listings l
    where l.id = listing_id and l.owner_id = (select auth.uid())));
create policy start_talk on public.ethio_talks for insert to authenticated
  with check (customer_id = (select auth.uid()) and exists (
    select 1 from public.ethio_listings l
    where l.id = listing_id and l.live and l.owner_id <> (select auth.uid())));
create policy visible_talk_messages on public.ethio_talk_messages for select to authenticated
  using (public.ethio_talk_member(talk_id));
create policy send_talk_message on public.ethio_talk_messages for insert to authenticated
  with check (sender_id = (select auth.uid()) and public.ethio_talk_member(talk_id));
