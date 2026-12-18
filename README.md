# TRIPSY

AI-Powered Travel Companion: platform perencana perjalanan personal untuk
wisata Indonesia.

Tugas Teknologi Bergerak
  
  Kelompok 05
  
  Anggota Kelompok (nama - nrp - usn github):
  
  1. Elsa Nuranggraeni - 5051241004 - elsagthb
  2. Shafiyah Zulmar A. - 5051241008 - shazz-sys
  3. Syafrizal Cesta Adabi - 5051241009 - Molecularitzy
  4. Dinny Maria Pical - 5051241026 - dinymariapical-max
  5. Ervian Adhyatma Evrianto - 5051241035 - ErviiaNai1ve
  6. Frederico Putra - 5051241038 - solusmation
  7. Jasmine Salsabila Zahra - 5051241039 - miinzz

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
├── lib/config/env.example.dart   template kredensial Supabase (salin jadi env.dart)
└── .gitignore           satu-satunya .gitignore untuk seluruh repo
```



1. **Siapkan kredensial Supabase (sekali saja).** Salin
   `lib/config/env.example.dart` menjadi `lib/config/env.dart`, lalu isi
   dengan URL dan key yang diberikan **Cesta** (sumber aslinya: Dashboard
   Supabase → **Project Settings → API Keys**):

   ```dart
   const supabaseUrlValue = 'https://<project-ref>.supabase.co';
   const supabasePublishableKeyValue = 'sb_publishable_...';
   ```

   - Pakai **publishable key** (atau *anon key* untuk proyek lama).
   - **Jangan** pakai *secret* / *service_role* key di Flutter.
   - `env.dart` sudah di-gitignore, jadi tidak ikut ter-push.
   - Tanpa file ini proyek **tidak bisa di-compile** (error
     `config/env.dart` tidak ditemukan).

2. **Jalankan** (atau tekan F5 di VS Code):

   ```bash
   flutter pub get
   flutter run -d chrome
   ```

3. **Supaya link konfirmasi email bisa dibuka di web** (port `flutter run`
   berubah-ubah): di Dashboard → **Authentication → URL Configuration →
   Redirect URLs**, tambahkan `http://localhost:*/**`.

## Database (Supabase)

Skema lengkap ada di `supabase/migrations/20261122000000_init_schema.sql`
(profil, destinasi, AI itinerary, ulasan & bookmark, Snapsy, RLS, storage,
RPC `home_feed`, data contoh).

Untuk proyek Supabase baru: buka **SQL Editor** di Dashboard, lalu jalankan
**semua file di `supabase/migrations/` berurutan** (urut nama file). Tempel
isinya, lalu **Run**. Skrip-skrip ini *idempotent*, jadi aman dijalankan ulang.

| File | Isi |
| --- | --- |
| `20261122000000_init_schema.sql` | Seluruh tabel, RLS, storage, seed |
| `20261129000000_save_itinerary_rpc.sql` | RPC `save_itinerary` (simpan itinerary lengkap dalam satu transaksi) |
| `20261129000001_explore_destinations_columns.sql` | Kolom tambahan halaman Jelajahi (`title`, `subtitle`, `photos`, `details`, ...) |
| `20261203000000_place_reviews.sql` | Tabel ulasan destinasi `place_reviews` + RPC `place_ratings` |
| `20261205000000_place_reviews_immutable.sql` | Rating hanya bisa dikirim sekali (tidak bisa diubah/dihapus) |
| `20261206000002_place_bookmarks.sql` | Tabel bookmark destinasi `place_bookmarks` |

Gambar ERD & use case diagram: `docs/diagram/` (buat ulang dengan
`python docs/diagram/generate.py`).

## AI penyusun itinerary (Edge Function)

`supabase/functions/generate-itinerary/index.ts` memanggil AI di sisi server
(format OpenAI Chat Completions, jadi bisa **Gemini, OpenAI, Groq**, dll.),
lalu menyimpan hasilnya lewat `save_itinerary` atas nama user yang login.
API key AI **tidak pernah** ada di aplikasi Flutter.

Setup (sekali, oleh satu orang):

1. **Secrets:** Dashboard → **Edge Functions → Secrets**. Pilih salah satu:

   | Secret | Gemini (gratis, dipakai sekarang) | OpenAI (berbayar) |
   | --- | --- | --- |
   | `OPENAI_API_KEY` | key dari [Google AI Studio](https://aistudio.google.com/apikey) | key dari platform.openai.com |
   | `OPENAI_BASE_URL` | `https://generativelanguage.googleapis.com/v1beta/openai` | *(kosongkan)* |
   | `OPENAI_MODEL` | **wajib**, nama model Gemini "flash" terbaru (lihat daftar model di Google AI Studio) | opsional, default `gpt-4o-mini` |
   | `OPENAI_FALLBACK_MODEL` | opsional, model lain yang dipakai bila model utama sibuk (503) | opsional |
   | `OPENAI_REASONING_EFFORT` | opsional, default `low` (`none` = tanpa *thinking*, `off` = tidak dikirim) | tidak perlu |

   Nama secret tetap berawalan `OPENAI_` karena formatnya OpenAI-compatible.
   Ganti provider cukup dengan mengganti secret, tanpa ubah kode.
2. **Deploy**, pilih salah satu:
   - Dashboard → **Edge Functions → Deploy a new function → Via Editor**,
     beri nama `generate-itinerary`, tempel isi `index.ts`, lalu deploy.
     Di pengaturan function, **matikan "Verify JWT"** (login sudah
     diperiksa di dalam kode).
   - Atau dengan Supabase CLI dari root repo:
     `supabase functions deploy generate-itinerary`
     (`verify_jwt = false` sudah diatur di `supabase/config.toml`).

Batas: maksimal 14 hari per itinerary AI.

## Data destinasi (Wikipedia)

Semua data destinasi (nama, deskripsi, foto, galeri, koordinat) diambil
**langsung dari Wikipedia bahasa Indonesia** oleh aplikasi, tanpa disimpan di
database dan tanpa seed (`lib/data/explore_repository.dart`).

- **Beranda & Jelajahi** menampilkan destinasi pilihan dari
  `lib/data/explore_destinations.dart`. File itu hanya berisi **judul artikel
  Wikipedia + kategori**. Tambah destinasi cukup dengan menambah satu baris.
- **Pencarian** di Jelajahi memanggil pencarian Wikipedia, lalu menyaring
  hanya tempat wisata (pantai, gunung, candi, danau, kota, dll.) berdasarkan
  deskripsi artikelnya.
- **Halaman detail** (`/explore/<Judul_Artikel>`) memuat paragraf pembuka
  dan galeri foto artikel, plus atribusi Wikipedia (CC BY-SA).
- Yang disimpan di Supabase **hanya ulasan dan bookmark** user (tabel
  `place_reviews` dan `place_bookmarks`), dikaitkan lewat ID halaman
  Wikipedia. Rata-rata rating diambil lewat RPC `place_ratings`.

## Fitur & status

| Fitur | Rute | Status |
| --- | --- | --- |
| Beranda | `/` | Selesai (statis) |
| Jelajahi | `/explore`, `/explore/:judul` | Selesai, data langsung dari Wikipedia + pencarian, rating (sekali per user), bookmark (mode "Tersimpan"), tautan Google Maps |
| Itinerary | `/itinerary`, `/itinerary/new`, `/itinerary/:id`, `/itinerary/:id/edit`, `/itinerary/:id/day/:dayId` | Selesai, **tersimpan di Supabase**, wajib login |
| AI penyusun itinerary | `/itinerary/ai` | Selesai (Edge Function + OpenAI) |
| Masuk / Daftar | `/auth` | Selesai (Supabase Auth, email + kata sandi) |
| Profil | `/profile` | Selesai, **tersimpan di Supabase** (nama, bio, foto profil, ubah kata sandi) |

### Itinerary

- Daftar trip, formulir baru/ubah, detail trip dengan ringkasan anggaran
  (total, budget, 4 kategori + progress bar), dan rincian per hari.
- Di rincian hari: tambah, ubah, hapus stop (ada tombol *Urungkan*), dan
  atur ulang urutan dengan menahan lalu menggeser ikon `≡`.
- Setiap perubahan langsung tampil, lalu disimpan otomatis ke Supabase
  (`lib/data/itinerary_store.dart`, konversi data di
  `lib/data/itinerary_db.dart`). Bila gagal tersimpan, muncul pesan merah.
- Prakiraan cuaca masih perkiraan sederhana (belum terhubung ke layanan
  cuaca).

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
