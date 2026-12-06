-- =====================================================================
-- kitara-zahtevki — shema baze (Supabase / Postgres)
-- =====================================================================
-- Ta datoteka je REKONSTRUKCIJA iz kode (index.html, nadzorna.html,
-- update_songs.sql), delno preverjena proti živi bazi 2026-12-06
-- (uuid ID-ji, privzeti status 'new', stolpci requests, songs.subcategory). Vrstice, označene z
-- "UGIBANJE", v kodi niso nedvoumno določene — preveri jih v Supabase
-- (Table Editor ali `supabase db dump --schema public`), preden se
-- zaneseš na to datoteko.
--
-- Vrstni red za novo (prazno) bazo:
--   1. schema.sql   (ta datoteka)
--   2. ../update_songs.sql, nato še enkrat schema.sql
--      (update_songs.sql dela DROP TABLE songs CASCADE: pobriše FK in RLS na songs)
--   3. auth_rls.sql (prijava) ALI rls_open_legacy.sql (stari PIN) — glej README.md
--   4. realtime.sql
--
-- Vse je napisano tako, da je varno pognati večkrat (if not exists).
-- =====================================================================

create extension if not exists pgcrypto;  -- gen_random_uuid()


-- ---------------------------------------------------------------------
-- songs — repertoar
-- Živa baza ima tudi stolpec subcategory (nadzorna.html ga prikazuje kot
-- podnaslov), ki ga update_songs.sql v repu NE ustvari — ponovni zagon
-- update_songs.sql bi podkategorije izbrisal.
-- ---------------------------------------------------------------------
create table if not exists public.songs (
  id           serial primary key,
  position     int     not null,
  category     text    not null,   -- Angleške | Slovenske | Italijanske | Španske | Ex-Yu
  subcategory  text,               -- UGIBANJE: tip in nullable (stolpec obstaja v živi bazi)
  artist       text    not null,
  title        text    not null,
  is_active    boolean not null default true
);
alter table public.songs add column if not exists subcategory text;


-- ---------------------------------------------------------------------
-- app_settings — ena sama vrstica z nastavitvami (id = true)
-- Koda: .from("app_settings").select("current_event").eq("id", true)
-- ---------------------------------------------------------------------
create table if not exists public.app_settings (
  id             boolean primary key default true,
  current_event  text,            -- ime trenutnega dogodka; null = ni aktivnega dogodka
  constraint app_settings_singleton check (id)   -- UGIBANJE: preprečuje drugo vrstico
);

insert into public.app_settings (id, current_event)
values (true, null)
on conflict (id) do nothing;


-- ---------------------------------------------------------------------
-- wishlist_requests — glasbene želje gostov (komadi, ki niso v repertoarju)
-- ---------------------------------------------------------------------
create table if not exists public.wishlist_requests (
  id          uuid primary key default gen_random_uuid(),  -- preverjeno v živi bazi
  created_at  timestamptz not null default now(),
  artist      text not null,
  title       text not null,
  guest_name  text,
  message     text,
  status      text not null default 'new',  -- new | playing_today | next_time | declined
  event_name  text                          -- kopija app_settings.current_event ob oddaji
);


-- ---------------------------------------------------------------------
-- requests — zahtevki gostov + Rokova "banka" in vidna čakalna vrsta
--
-- Življenjski cikel (iz komentarjev v nadzorna.html):
--   status='new'                                   → nov zahtevek gosta
--   status='accepted', released_to_queue=false     → v Rokovi zasebni banki
--   status='accepted', released_to_queue=true      → v vidni čakalni vrsti
--   played_at not null                             → odigrano
--   status='rejected' (+ merged_into)              → zavrnjeno / združeno v drug vnos
-- ---------------------------------------------------------------------
create table if not exists public.requests (
  id                 uuid primary key default gen_random_uuid(),  -- preverjeno v živi bazi
  created_at         timestamptz not null default now(),

  song_id            int,            -- null, kadar gre za glasbeno željo (wish_*)
  wish_title         text,           -- naslov iz wishlist_requests, kadar song_id is null
  wish_artist        text,
  wishlist_id        uuid,           -- povezava na izvirno željo

  guest_name         text not null,  -- npr. "Rok (sam izbral)", "Gost", "Ana + Miha"
  amount             numeric(10,2) not null default 0,  -- UGIBANJE: tip numeric(10,2); napitnina v €
  message            text,

  status             text not null default 'new',       -- new | accepted | rejected
  released_to_queue  boolean not null default false,
  queue_order        int,            -- vrstni red v banki oz. vidni vrsti
  played_at          timestamptz,
  merged_into        uuid,           -- id vnosa, v katerega je bil ta združen
  event_name         text            -- kopija app_settings.current_event ob oddaji
);

-- Tuji ključi so UGIBANJE (koda jih ne zahteva). Pozor: update_songs.sql
-- naredi `drop table songs cascade`, kar requests_song_id_fkey tiho odstrani —
-- po ponovnem zagonu update_songs.sql ponovno poženi spodnji blok.
do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'requests_song_id_fkey') then
    alter table public.requests
      add constraint requests_song_id_fkey
      foreign key (song_id) references public.songs(id) on delete set null;
  end if;
  if not exists (select 1 from pg_constraint where conname = 'requests_wishlist_id_fkey') then
    alter table public.requests
      add constraint requests_wishlist_id_fkey
      foreign key (wishlist_id) references public.wishlist_requests(id) on delete set null;
  end if;
  if not exists (select 1 from pg_constraint where conname = 'requests_merged_into_fkey') then
    alter table public.requests
      add constraint requests_merged_into_fkey
      foreign key (merged_into) references public.requests(id) on delete set null;
  end if;
end $$;

create index if not exists requests_event_name_idx on public.requests (event_name);
create index if not exists requests_status_idx     on public.requests (status);
create index if not exists wishlist_event_name_idx on public.wishlist_requests (event_name);


-- ---------------------------------------------------------------------
-- setlist_presets — shranjene setliste (predloge)
-- ---------------------------------------------------------------------
create table if not exists public.setlist_presets (
  id          uuid primary key default gen_random_uuid(),  -- UGIBANJE: uuid
  created_at  timestamptz not null default now(),
  name        text not null,
  sets        jsonb,   -- seznam setov: [[songId, songId, ...], [ ... ]]
  song_ids    jsonb    -- vsi komadi v enem seznamu (sets.flat()); starejše predloge imajo samo to
                       -- UGIBANJE: lahko je tudi int[] — koda deluje z obojim
);
