-- Auth is managed by Supabase. The role in the profile is a UI preference only.
create table public.ethio_profiles (
  id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  display_name text not null default '' check (length(display_name) <= 120),
  account_name text not null default '' check (length(account_name) <= 120),
  phone text not null default '' check (phone = '' or phone ~ '^[79][0-9]{8}$'),
  role text not null check (role in ('owner','customer')),
  dark boolean not null default false,
  language smallint not null default 0 check (language between 0 and 2)
);

create table public.ethio_listings (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  name text not null check (length(trim(name)) between 1 and 160),
  category text not null check (length(trim(category)) between 1 and 80),
  area text not null check (length(trim(area)) between 1 and 300),
  about text not null check (length(trim(about)) between 1 and 5000),
  live boolean not null default true,
  listing_type text not null default 'place' check (listing_type in ('place','service')),
  service_mode text check (service_mode in ('on_site','mobile','both')),
  service_areas text[] not null default '{}' check (cardinality(service_areas) <= 100),
  price_type text check (price_type in ('fixed','range','starting_from')),
  price_min numeric(14,2) check (price_min >= 0 and price_min <> 'NaN'),
  price_max numeric(14,2) check (price_max >= price_min and price_max <> 'NaN'),
  is_emergency boolean not null default false,
  phone text not null default '' check (phone = '' or phone ~ '^[79][0-9]{8}$'),
  telegram text not null default '' check (telegram ~ '^[a-zA-Z0-9_]{0,64}$'),
  whatsapp text not null default '' check (whatsapp = '' or whatsapp ~ '^[0-9]{9,15}$'),
  landmark text not null default '' check (length(landmark) <= 300),
  latitude double precision check (latitude between -90 and 90),
  longitude double precision check (longitude between -180 and 180),
  hours text[] not null check (cardinality(hours) = 7),
  payments text[] not null default '{}',
  menu jsonb not null default '[]' check (jsonb_typeof(menu) = 'array' and jsonb_array_length(menu) <= 500),
  photo_url text check (photo_url ~ '^https://[^[:space:]]+$' and length(photo_url) <= 2048),
  check (coalesce(array_ndims(service_areas),1)=1 and array_position(service_areas,null) is null),
  check (array_ndims(hours)=1 and array_position(hours,null) is null),
  check (coalesce(array_ndims(payments),1)=1 and array_position(payments,null) is null),
  check (octet_length(service_areas::text) <= 8000 and octet_length(hours::text) <= 512
         and octet_length(payments::text) <= 512 and octet_length(menu::text) <= 65536),
  check ((latitude is null) = (longitude is null)),
  check ((listing_type = 'place' and service_mode is null and cardinality(service_areas) = 0 and not is_emergency)
      or (listing_type = 'service' and service_mode is not null and phone <> '' and menu = '[]')),
  check (service_mode is distinct from 'mobile' or latitude is null),
  check (service_mode not in ('mobile', 'both') or length(trim(array_to_string(service_areas,''))) > 0),
  check (case when price_type = 'range' then price_min is not null and price_max is not null
              else price_max is null end)
);
create index ethio_listing_owner on public.ethio_listings(owner_id);
create index ethio_listing_feed on public.ethio_listings(created_at desc, id) where live;

create table public.ethio_reviews (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.ethio_listings(id) on delete cascade,
  author_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  author text not null check (length(trim(author)) between 1 and 120),
  rating smallint not null check (rating between 1 and 5),
  note text not null check (length(trim(note)) between 1 and 5000),
  reply text not null default '' check (length(reply) <= 1500),
  photo_url text check (photo_url ~ '^https://[^[:space:]]+$' and length(photo_url) <= 2048),
  created_at timestamptz not null default now()
);
create index ethio_review_listing on public.ethio_reviews(listing_id);
create index ethio_review_author on public.ethio_reviews(author_id);

create table public.ethio_bookmarks (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  listing_id uuid not null references public.ethio_listings(id) on delete cascade,
  primary key (user_id, listing_id)
);
create index ethio_bookmark_listing on public.ethio_bookmarks(listing_id);
create table public.ethio_votes (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  review_id uuid not null references public.ethio_reviews(id) on delete cascade,
  primary key (user_id, review_id)
);
create index ethio_vote_review on public.ethio_votes(review_id);
create table public.ethio_views (
  listing_id uuid primary key references public.ethio_listings(id) on delete cascade,
  total bigint not null default 0
);

alter table public.ethio_profiles enable row level security;
alter table public.ethio_listings enable row level security;
alter table public.ethio_reviews enable row level security;
alter table public.ethio_bookmarks enable row level security;
alter table public.ethio_votes enable row level security;
alter table public.ethio_views enable row level security;

revoke all on public.ethio_profiles, public.ethio_listings, public.ethio_reviews,
  public.ethio_bookmarks, public.ethio_votes, public.ethio_views from public, anon, authenticated;
grant select, insert, update on public.ethio_profiles to authenticated;
grant select, insert, update, delete on public.ethio_listings to authenticated;
grant select (id,listing_id,author,rating,note,photo_url,created_at,reply),
  insert (id,listing_id,author,rating,note,photo_url), update (reply)
  on public.ethio_reviews to authenticated;
grant select, insert, delete on public.ethio_bookmarks, public.ethio_votes to authenticated;

create policy own_profile on public.ethio_profiles for all to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));
create policy visible_listings on public.ethio_listings for select to authenticated
  using (live or owner_id = (select auth.uid()));
create policy manage_own_listings on public.ethio_listings for all to authenticated
  using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));
create policy visible_reviews on public.ethio_reviews for select to authenticated
  using (exists (select 1 from public.ethio_listings l where l.id = listing_id));
create policy review_live_listing on public.ethio_reviews for insert to authenticated
  with check (author_id = (select auth.uid()) and exists (
    select 1 from public.ethio_listings l where l.id = listing_id and l.live));
-- Only the reply column is writable. Authors cannot impersonate an owner.
create policy owner_reply on public.ethio_reviews for update to authenticated
  using (exists (select 1 from public.ethio_listings l
    where l.id = listing_id and l.owner_id = (select auth.uid())));
create policy own_bookmarks on public.ethio_bookmarks for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()) and exists (
    select 1 from public.ethio_listings l where l.id = listing_id and l.live));
create policy own_votes on public.ethio_votes for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()) and exists (
    select 1 from public.ethio_reviews r where r.id = review_id));

-- Expose counts only. Do not expose other customers' saved lists or votes.
create function public.ethio_record_view(target uuid) returns void
language sql security definer set search_path = '' as $$
  insert into public.ethio_views as v (listing_id, total)
  select id, 1 from public.ethio_listings
    where id = target and live and auth.uid() is not null and owner_id <> auth.uid()
  on conflict (listing_id) do update set total = v.total + 1;
$$;
create function public.ethio_activity()
returns table(listing_id uuid, views bigint, saves bigint)
language sql stable security definer set search_path = '' as $$
  select l.id, coalesce(v.total,0),
    (select count(*) from public.ethio_bookmarks b where b.listing_id=l.id)
  from public.ethio_listings l left join public.ethio_views v on v.listing_id=l.id
  where l.owner_id = auth.uid();
$$;
create function public.ethio_helpful()
returns table(review_id uuid, others bigint, voted boolean)
language sql stable security definer set search_path = '' as $$
  select r.id, count(*) filter (where v.user_id <> auth.uid()), bool_or(v.user_id = auth.uid())
  from public.ethio_votes v join public.ethio_reviews r on r.id=v.review_id
  join public.ethio_listings l on l.id=r.listing_id
  where (l.live or l.owner_id=auth.uid()) and auth.uid() is not null group by r.id;
$$;
revoke all on function public.ethio_record_view(uuid), public.ethio_activity(), public.ethio_helpful() from public, anon;
grant execute on function public.ethio_record_view(uuid), public.ethio_activity(), public.ethio_helpful() to authenticated;
