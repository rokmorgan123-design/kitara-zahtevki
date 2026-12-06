-- kitara-zahtevki — realtime (velja ne glede na izbrana pravila dostopa)
-- =====================================================================
-- Realtime: obe strani poslušata spremembe (postgres_changes) na
-- requests, nadzorna pa tudi na wishlist_requests.
-- =====================================================================
do $$
begin
  if not exists (select 1 from pg_publication_tables
                 where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'requests') then
    alter publication supabase_realtime add table public.requests;
  end if;
  if not exists (select 1 from pg_publication_tables
                 where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'wishlist_requests') then
    alter publication supabase_realtime add table public.wishlist_requests;
  end if;
end $$;
