-- =====================================================================
-- kitara-zahtevki — ODPRTA pravila dostopa (RLS) in realtime
-- =====================================================================
-- !!! ZASTARELO, KO JE UVEDENA PRIJAVA !!!
-- Ta datoteka opisuje pravila, ki jih potrebuje STARA nadzorna plošča
-- s PIN-om. Ko nadzorna plošča uporablja prijavo (Supabase Auth), jo
-- nadomesti supabase/auth_rls.sql. Takrat te datoteke NE poganjaj:
-- Postgres pravila ene tabele med seboj združi z OR, zato bi ta odprta
-- pravila tiho razveljavila stroga pravila iz auth_rls.sql.
-- Realtime je v ločeni datoteki realtime.sql.
-- =====================================================================
-- STANJE: imena in ukazi pravil ustrezajo živi bazi (prebrano 2026-12-06).
-- Natančni izrazi (using / with check) in vloge so UGIBANJE (using true),
-- ker so bila prebrana samo imena — primerjaj s Supabase → Authentication
-- → Policies.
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
drop policy if exists "public read songs" on public.songs;
create policy "public read songs" on public.songs
  for select using (true);


-- ---------- app_settings: branje + posodobitev trenutnega dogodka ----------
drop policy if exists "public read settings" on public.app_settings;
create policy "public read settings" on public.app_settings
  for select using (true);

drop policy if exists "public update settings" on public.app_settings;
create policy "public update settings" on public.app_settings
  for update using (true) with check (true);


-- ---------- requests: branje, vstavljanje, posodabljanje ----------
-- V živi bazi NI pravila za DELETE. Posledica: gumb "izbriši dogodek"
-- v nadzorna.html → Statistika ne izbriše ničesar (RLS tiho vrne 0 vrstic,
-- brez napake). Koda zato "odstranjuje" prek status='rejected'.
drop policy if exists "public read requests" on public.requests;
create policy "public read requests" on public.requests
  for select using (true);

drop policy if exists "public insert requests" on public.requests;
create policy "public insert requests" on public.requests
  for insert with check (true);

drop policy if exists "public update requests" on public.requests;
create policy "public update requests" on public.requests
  for update using (true) with check (true);


-- ---------- wishlist_requests: enako kot requests (tudi brez DELETE) ----------
drop policy if exists "public read wishlist" on public.wishlist_requests;
create policy "public read wishlist" on public.wishlist_requests
  for select using (true);

drop policy if exists "public insert wishlist" on public.wishlist_requests;
create policy "public insert wishlist" on public.wishlist_requests
  for insert with check (true);

drop policy if exists "public update wishlist" on public.wishlist_requests;
create policy "public update wishlist" on public.wishlist_requests
  for update using (true) with check (true);


-- ---------- setlist_presets: vse (uporablja samo nadzorna) ----------
drop policy if exists "Allow all on setlist_presets" on public.setlist_presets;
create policy "Allow all on setlist_presets" on public.setlist_presets
  for all using (true) with check (true);
