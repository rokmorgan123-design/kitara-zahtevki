# Supabase: shema in pravila dostopa

Datoteke za ponovno postavitev baze aplikacije od začetka (npr. nov Supabase projekt).

| Datoteka | Kaj naredi |
|---|---|
| `schema.sql` | Ustvari tabele `songs`, `app_settings`, `requests`, `wishlist_requests`, `setlist_presets` |
| `auth_rls.sql` | Stroga pravila dostopa za nadzorno ploščo s prijavo (pripravlja ga ločena sprememba za prijavo) |
| `realtime.sql` | Doda `requests` in `wishlist_requests` v realtime (potrebno v obeh primerih) |
| `rls_open_legacy.sql` | Odprta pravila za staro nadzorno ploščo s PIN-om. **Zastarelo, ko je uvedena prijava** |
| `../update_songs.sql` | Napolni repertoar (86 komadov) |

## Postavitev nove baze

1. Supabase → SQL Editor → prilepi in poženi `schema.sql`.
2. Poženi `../update_songs.sql` (napolni repertoar), nato še enkrat `schema.sql`. Ker `update_songs.sql` naredi `drop table songs cascade`, izgine tuji ključ `requests.song_id → songs.id` in RLS na `songs`. Zato pravila dostopa vedno poženi šele **po** `update_songs.sql`, tudi ob vsaki kasnejši posodobitvi repertoarja.
3. Pravila dostopa, **samo ena od dveh možnosti**:
   - nadzorna plošča s prijavo: `auth_rls.sql`,
   - stara nadzorna plošča s PIN-om: `rls_open_legacy.sql`.

   Nikoli ne poganjaj `rls_open_legacy.sql` po `auth_rls.sql`: odprta in stroga pravila se združijo z OR, zato bi bila baza spet odprta za vse.
4. Poženi `realtime.sql`.
5. V `index.html` in `nadzorna.html` zamenjaj `SUPABASE_URL` in `SUPABASE_KEY` z vrednostmi novega projekta.

Vse datoteke so varne za večkraten zagon. Preizkušene na Postgres 16.

## Kaj je ugibanje

Shema je **rekonstruirana iz kode**, ne izvožena iz žive baze. Mesta z oznako `UGIBANJE` v `schema.sql`:

- ID-ji tabel `requests`, `wishlist_requests`, `setlist_presets` so `uuid` (koda jih obravnava kot nize).
- `amount` je `numeric(10,2)`.
- `setlist_presets.sets` in `song_ids` sta `jsonb` (`song_ids` je morda `int[]`).
- Tuji ključi in indeksi.
- `app_settings` ima omejitev, da obstaja samo ena vrstica.

Za natančno primerjavo z živo bazo: `supabase db dump --schema public` (Supabase CLI) ali Table Editor.

## Varnost

Gostje in nadzorna plošča uporabljata **isti javni ključ**, nadzorna plošča pa je zaščitena samo s PIN-om v brskalniku (PIN je viden v kodi). Baza zato ne loči Roka od gosta, in `rls_open_legacy.sql` mora dovoliti vsakomur branje, spreminjanje in brisanje zahtevkov, želja in setlist — sicer nadzorna plošča ne bi delovala.

To pomeni, da lahko kdorkoli, ki odpre kodo strani, npr. izbriše vse zahtevke ali prebere imena in sporočila gostov. Prava rešitev je prijava za Roka (Supabase Auth) in strožja pravila v `auth_rls.sql`, ki pisanje dovolijo samo prijavljenemu uporabniku. Ko je to uvedeno, `rls_open_legacy.sql` ostane samo kot zapis prejšnjega stanja.
