-- ============================================================
-- Zaščita baze: gostje lahko samo oddajo zahtevek/željo in berejo
-- vrsto; vse ostalo (urejanje, brisanje, setliste, dogodki) lahko
-- samo prijavljen lastnik (Rok) prek Supabase Auth.
--
-- KAKO ZAGNATI (enkrat):
--   1. Supabase -> Authentication -> Users -> "Add user": ustvari
--      svoj račun (e-pošta + močno geslo), označi "Auto confirm".
--   2. Authentication -> Sign In / Providers: IZKLOPI "Allow new
--      users to sign up", da si nihče drug ne more narediti računa.
--   3. Spodaj v vrstici "insert into public.admin_users" zamenjaj
--      TVOJ_EMAIL s svojo e-pošto (tega ne commitaj v repo).
--   4. SQL Editor -> prilepi celo datoteko -> Run.
--
-- POMEMBNO: update_songs.sql tabelo songs pobriše in ustvari na novo
-- brez RLS. Po vsakem zagonu update_songs.sql ponovno zaženi to
-- datoteko, sicer lahko kdorkoli spreminja repertoar.
-- ============================================================

-- 1) Seznam skrbnikov + pomožna funkcija -----------------------
create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade
);
alter table public.admin_users enable row level security;
-- brez politik: tabela ni berljiva prek API-ja

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from public.admin_users where user_id = auth.uid());
$$;
revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to anon, authenticated;

insert into public.admin_users (user_id)
select id from auth.users where email = 'TVOJ_EMAIL'
on conflict do nothing;

-- 2) Pobriši vse obstoječe politike na teh tabelah ---------------
do $$
declare r record;
begin
  for r in
    select schemaname, tablename, policyname from pg_policies
    where schemaname = 'public'
      and tablename in ('songs','requests','wishlist_requests','app_settings','setlist_presets')
  loop
    execute format('drop policy %I on %I.%I', r.policyname, r.schemaname, r.tablename);
  end loop;
end $$;

-- 3) Vklopi RLS --------------------------------------------------
alter table public.songs             enable row level security;
alter table public.requests          enable row level security;
alter table public.wishlist_requests enable row level security;
alter table public.app_settings      enable row level security;
alter table public.setlist_presets   enable row level security;

-- 4) Gostje (anon) -----------------------------------------------
-- Branje: seznam komadov, trenutni dogodek, vrsta zahtevkov.
create policy "javno branje komadov"   on public.songs        for select using (true);
create policy "javno branje dogodka"   on public.app_settings for select using (true);
create policy "javno branje zahtevkov" on public.requests     for select using (true);

-- Oddaja: gost lahko vstavi le nov zahtevek/željo.
create policy "gost odda zahtevek" on public.requests
  for insert to anon, authenticated with check (true);
create policy "gost odda zeljo" on public.wishlist_requests
  for insert to anon, authenticated with check (true);

-- Gost sme izpolniti samo ta polja; status, vrstni red, played_at,
-- merged_into ... vedno dobijo privzete vrednosti iz baze.
revoke insert, update, delete on public.requests          from anon;
revoke insert, update, delete on public.wishlist_requests from anon;
revoke insert, update, delete on public.songs             from anon;
revoke insert, update, delete on public.app_settings      from anon;
revoke all                    on public.setlist_presets   from anon;
revoke select                 on public.wishlist_requests from anon;
grant insert (id, song_id, guest_name, amount, message, event_name) on public.requests to anon;
grant insert (id, artist, title, guest_name, message, event_name) on public.wishlist_requests to anon;

-- 5) Lastnik (prijavljen + v admin_users) lahko vse --------------
create policy "admin vse" on public.songs             for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admin vse" on public.requests          for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admin vse" on public.wishlist_requests for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admin vse" on public.app_settings      for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admin vse" on public.setlist_presets   for all to authenticated using (public.is_admin()) with check (public.is_admin());
