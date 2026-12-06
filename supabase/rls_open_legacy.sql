-- =====================================================================
-- kitara-zahtevki — ODPRTA pravila dostopa (RLS) in realtime
-- =====================================================================
-- !!! ZASTARELO, KO JE UVEDENA PRIJAVA !!!
-- Ta datoteka opisuje pravila, ki jih potrebuje STARA nadzorna plošča
-- s PIN-om. Ko nadzorna plošča uporablja prijavo (Supabase Auth), jo
-- nadomesti supabase/auth_rls.sql. Takrat te datoteke NE poganjaj:
-- Postgres pravila ene tabele med seboj združi z OR, zato bi ta odprta
-- pravila tiho razveljavila stroga pravila iz auth_rls.sql.
-- Realtime del (na koncu) velja za obe različici.
-- =====================================================================
-- STANJE: to so pravila, ki jih aplikacija v trenutni obliki POTREBUJE,
-- rekonstruirana iz kode. Dejanskih pravil v Supabase nisem videl —
-- primerjaj s Supabase → Authentication → Policies.
--
-- POMEMBNO: obe strani (gostje v index.html IN Rok v nadzorna.html)
-- dostopata z istim javnim (anon) ključem. Nadzorna plošča je zaščitena
-- samo s PIN-om v brskalniku, zato baza ne loči Roka od gosta. Posledica:
-- spodnja pravila dovoljujejo VSAKOMUR, ki pozna javni ključ (je v kodi),
-- da bere, spreminja in briše zahtevke, želje in setliste.
-- Strožja pravila bi nadzorno ploščo pokvarila, dokler ta ne uporablja
-- prave prijave (Supabase Auth). Glej README.md → "Varnost".
--
-- Varno za večkraten zagon (drop policy if exists).
-- =====================================================================

alter table public.songs             enable row level security;
alter table public.app_settings      enable row level security;
alter table public.requests          enable row level security;
alter table public.wishlist_requests enable row level security;
alter table public.setlist_presets   enable row level security;


-- ---------- songs: samo branje (repertoar se ureja prek SQL editorja) ----------
drop policy if exists "songs_select_all" on public.songs;
create policy "songs_select_all" on public.songs
  for select to anon, authenticated using (true);


-- ---------- app_settings: branje + posodobitev trenutnega dogodka ----------
-- index.html bere current_event, nadzorna.html ga nastavi (update).
drop policy if exists "app_settings_select_all" on public.app_settings;
create policy "app_settings_select_all" on public.app_settings
  for select to anon, authenticated using (true);

drop policy if exists "app_settings_update_all" on public.app_settings;
create policy "app_settings_update_all" on public.app_settings
  for update to anon, authenticated using (true) with check (true);


-- ---------- requests: branje, vstavljanje, posodabljanje, brisanje ----------
-- select: gostje vidijo vrsto in status svoje želje; nadzorna bere vse
-- insert: gostje oddajo zahtevek; nadzorna doda komade v banko
-- update: nadzorna (sprejmi/zavrni/v vrsto/odigrano/vrstni red)
-- delete: nadzorna → Statistika → "izbriši dogodek"
drop policy if exists "requests_select_all" on public.requests;
create policy "requests_select_all" on public.requests
  for select to anon, authenticated using (true);

drop policy if exists "requests_insert_all" on public.requests;
create policy "requests_insert_all" on public.requests
  for insert to anon, authenticated with check (true);

drop policy if exists "requests_update_all" on public.requests;
create policy "requests_update_all" on public.requests
  for update to anon, authenticated using (true) with check (true);

drop policy if exists "requests_delete_all" on public.requests;
create policy "requests_delete_all" on public.requests
  for delete to anon, authenticated using (true);


-- ---------- wishlist_requests: enako kot requests ----------
drop policy if exists "wishlist_select_all" on public.wishlist_requests;
create policy "wishlist_select_all" on public.wishlist_requests
  for select to anon, authenticated using (true);

drop policy if exists "wishlist_insert_all" on public.wishlist_requests;
create policy "wishlist_insert_all" on public.wishlist_requests
  for insert to anon, authenticated with check (true);

drop policy if exists "wishlist_update_all" on public.wishlist_requests;
create policy "wishlist_update_all" on public.wishlist_requests
  for update to anon, authenticated using (true) with check (true);

drop policy if exists "wishlist_delete_all" on public.wishlist_requests;
create policy "wishlist_delete_all" on public.wishlist_requests
  for delete to anon, authenticated using (true);


-- ---------- setlist_presets: vse (uporablja samo nadzorna) ----------
drop policy if exists "presets_select_all" on public.setlist_presets;
create policy "presets_select_all" on public.setlist_presets
  for select to anon, authenticated using (true);

drop policy if exists "presets_insert_all" on public.setlist_presets;
create policy "presets_insert_all" on public.setlist_presets
  for insert to anon, authenticated with check (true);

drop policy if exists "presets_update_all" on public.setlist_presets;
create policy "presets_update_all" on public.setlist_presets
  for update to anon, authenticated using (true) with check (true);

drop policy if exists "presets_delete_all" on public.setlist_presets;
create policy "presets_delete_all" on public.setlist_presets
  for delete to anon, authenticated using (true);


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
