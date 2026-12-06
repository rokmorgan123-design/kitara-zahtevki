# Supabase: shema in pravila dostopa

Datoteke za ponovno postavitev baze aplikacije od začetka (npr. nov Supabase projekt).

| Datoteka | Kaj naredi |
|---|---|
| `schema.sql` | Ustvari tabele `songs`, `app_settings`, `requests`, `wishlist_requests`, `setlist_presets` |
| `rls.sql` | Vklopi RLS, doda pravila dostopa in doda tabele v realtime |
| `../update_songs.sql` | Napolni repertoar (86 komadov) |

## Postavitev nove baze

1. Supabase → SQL Editor → prilepi in poženi `schema.sql`.
2. Enako za `rls.sql`.
3. Enako za `../update_songs.sql`, nato še enkrat `schema.sql` (ker `update_songs.sql` z `drop table songs cascade` odstrani tuji ključ `requests.song_id → songs.id`).
4. V `index.html` in `nadzorna.html` zamenjaj `SUPABASE_URL` in `SUPABASE_KEY` z vrednostmi novega projekta.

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

Gostje in nadzorna plošča uporabljata **isti javni ključ**, nadzorna plošča pa je zaščitena samo s PIN-om v brskalniku (PIN je viden v kodi). Baza zato ne loči Roka od gosta, in `rls.sql` mora dovoliti vsakomur branje, spreminjanje in brisanje zahtevkov, želja in setlist — sicer nadzorna plošča ne bi delovala.

To pomeni, da lahko kdorkoli, ki odpre kodo strani, npr. izbriše vse zahtevke ali prebere imena in sporočila gostov. Prava rešitev je prijava za Roka (Supabase Auth) in strožja pravila, ki pisanje dovolijo samo prijavljenemu uporabniku.
