grant select on public.ethio_listings to anon;
grant select (id, listing_id, author, rating, note, photo_url, created_at, reply) on public.ethio_reviews to anon;

drop policy if exists public_read_listings on public.ethio_listings;
create policy public_read_listings on public.ethio_listings
  for select to anon
  using (live or owner_id = (select auth.uid()));

drop policy if exists public_read_reviews on public.ethio_reviews;
create policy public_read_reviews on public.ethio_reviews
  for select to anon
  using (exists (select 1 from public.ethio_listings l where l.id = listing_id and l.live));
