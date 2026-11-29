# TRIPSY

AI-Powered Travel Companion: platform perencana perjalanan personal untuk
wisata Indonesia. Tugas Teknologi Bergerak, Kelompok 05.

- **Frontend:** Flutter (Web + Android), di root repo
- **Backend:** Supabase (Postgres + Auth + Storage + Edge Function), di `supabase/`

## Struktur

```
tripsyyy/
├── lib/                 kode Flutter (lihat rincian di bawah)
├── assets/images/       gambar (opsional, ada placeholder jika kosong)
├── android/  web/       folder platform Flutter
├── supabase/
│   ├── config.toml      konfigurasi Supabase CLI
│   └── migrations/      skema database (SQL)
├── pubspec.yaml
├── env.example.json     template kredensial Supabase untuk Flutter
└── .gitignore           satu-satunya .gitignore untuk seluruh repo
```

## Menjalankan aplikasi

1. **Siapkan kredensial Supabase.** Salin `env.example.json` menjadi `env.json`,
   lalu isi dari Dashboard Supabase (**Project Settings → API Keys**):

   ```json
   {
     "SUPABASE_URL": "https://<project-ref>.supabase.co",
     "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_..."
   }
   ```

   - Pakai **publishable key** (atau *anon key* untuk proyek lama).
   - **Jangan** pakai *secret* / *service_role* key di Flutter.
   - `env.json` sudah di-gitignore, jadi **jangan di-commit**.

2. **Jalankan:**

   ```bash
   flutter pub get
   flutter run -d chrome --dart-define-from-file=env.json
   ```

   Tanpa `--dart-define-from-file=env.json` aplikasi akan berhenti dengan
   pesan error karena URL/key kosong.

## Database (Supabase)

Skema lengkap ada di `supabase/migrations/20261122000000_init_schema.sql`
(profil, destinasi, AI itinerary, ulasan & bookmark, Snapsy, RLS, storage,
RPC `home_feed`, data contoh).

Untuk proyek Supabase baru: buka **SQL Editor** di Dashboard, tempel seluruh
isi file tersebut, lalu **Run**. Skrip ini *idempotent*, jadi aman dijalankan
ulang.

## Fitur & status

| Fitur | Rute | Status |
| --- | --- | --- |
| Beranda | `/` | Selesai (statis) |
| Explore | `/explore` | UI selesai, data dari `lib/data/explore_destinations.dart` |
| Itinerary | `/itinerary`, `/itinerary/new`, `/itinerary/:id`, `/itinerary/:id/edit`, `/itinerary/:id/day/:dayId` | UI selesai, data **di memori** |
| Profil | `/profile` | UI selesai, data **di memori** |
| Masuk / Daftar | `/auth` | Halaman sementara |
| AI penyusun itinerary | - | Belum (rencana: Supabase Edge Function) |

Supabase sudah diinisialisasi di `lib/main.dart` (akses lewat getter
`supabase`), tetapi halaman-halaman di atas **belum** membaca/menulis ke
database.

### Itinerary

- Daftar trip, formulir baru/ubah, detail trip dengan ringkasan anggaran
  (total, budget, 4 kategori + progress bar), dan rincian per hari.
- Di rincian hari: tambah, ubah, hapus stop (ada tombol *Urungkan*), dan
  atur ulang urutan dengan menahan lalu menggeser ikon `≡`.
- Data contoh di `lib/data/sample_itineraries.dart` (Jawa Tengah, Jawa Timur,
  Bali). Kembali ke data contoh setiap aplikasi dimuat ulang.
- Prakiraan cuaca masih data contoh.

## Rincian `lib/`

```
lib/
  main.dart      inisialisasi Supabase, rute, lokalisasi Indonesia
  theme.dart     warna (AppColors), breakpoint responsif, font serif
  models/        itinerary, explore_destination, user_profile
  data/          itinerary_store, sample_itineraries, explore_destinations,
                 explore_store, profile_repository
  utils/         formatters (Rupiah, tanggal & jam bahasa Indonesia)
  pages/         home, explore, profile, placeholder,
                 itinerary_list, itinerary_form, itinerary_detail, day_detail
  widgets/       navbar, bottom_menu_bar, hero_section, destinations_section,
                 features_section, footer, explore_card, explore_editor_sheet,
                 itinerary_card, itinerary_common, budget_summary_card,
                 stop_editor_sheet, profile_edit_sheet, app_container,
                 asset_photo, tripsy_logo, responsive_grid
```

## Catatan

- **Aset gambar:** salin ke `assets/images/` dengan nama `tripsy-logo.png`,
  `hero-travel.jpg`, `dest-bali.jpg`, `dest-raja-ampat.jpg`,
  `dest-yogyakarta.jpg`, `dest-labuan-bajo.jpg`. Tanpa file ini aplikasi
  tetap jalan dengan placeholder.
- **Bahasa:** pemilih tanggal/jam memakai `flutter_localizations` (id_ID).
- **Navbar:** menu tengah hanya tampil di layar >= 768 px. Di layar sempit,
  navigasi lewat bottom menu bar.
