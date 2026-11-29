<<<<<<< HEAD
# Tripsy (Flutter)

Port Tripsy dari HTML + Tailwind ke Flutter: **Beranda** dan fitur
**Itinerary** (menu Trip). Tanpa paket tambahan dari pub.dev (tidak memakai
google_fonts, url_launcher, shared_preferences, dsb.), jadi aman dari error
native assets `objective_c`. Satu-satunya tambahan di `pubspec.yaml` adalah
`flutter_localizations` (bagian dari SDK Flutter) agar pemilih tanggal/jam
berbahasa Indonesia.

## Menjalankan

Folder zip ini hanya berisi kode (`lib/`, `pubspec.yaml`, `assets/`). Folder
platform (`web/`, `android/`, `ios/`, ...) belum ada. Pilih salah satu:

**A. Jadikan folder ini proyek utuh**

```bash
cd tripsy_flutter
flutter create . --project-name tripsy_app --platforms=web,android,ios
flutter pub get
flutter run -d chrome
```

> `flutter create .` tidak menimpa `lib/` dan `pubspec.yaml` Anda yang sudah
> ada, tetapi akan membuat `test/widget_test.dart` yang merujuk `MyApp`.
> **Hapus file itu** (atau ubah ke `TripsyApp`) supaya tidak error.

**B. Masukkan ke proyek yang sudah ada**

1. Hapus isi `lib/` proyek Anda, lalu salin seluruh folder `lib/` dari zip ini.
2. Di `pubspec.yaml` proyek Anda: hapus `google_fonts` dan `url_launcher`
   jika ada, tambahkan `flutter_localizations` (lihat `pubspec.yaml` zip ini)
   dan `assets/images/`.
3. Hapus `test/widget_test.dart` jika ada.
4. `flutter clean && flutter pub get && flutter run -d chrome`

## Fitur Itinerary

Dibuka dari menu **Itinerary** yang sudah ada di navbar (tidak ada menu baru
yang ditambahkan; navbar hanya menandai "Itinerary" sebagai aktif).

| Rute | Halaman |
| --- | --- |
| `/itinerary` | **Itinerary Saya**: daftar kartu trip (destinasi, rentang tanggal + durasi, jumlah peserta) dan tombol `+` melayang di kanan bawah |
| `/itinerary/new` | Formulir itinerary baru: lokasi tujuan, tanggal berangkat/pulang, jumlah peserta, kategori, budget (opsional) |
| `/itinerary/:id` | Detail trip: metadata, ringkasan anggaran (total, budget, 4 kategori + progress bar), kartu jadwal harian |
| `/itinerary/:id/edit` | Ubah itinerary (tanggal diubah → hari yang masih ada tetap menyimpan stop-nya) |
| `/itinerary/:id/day/:dayId` | Rincian hari: cuaca, jumlah stop, biaya harian per kategori, daftar stop, navigasi sebelumnya/berikutnya/daftar hari |

Di halaman rincian hari: tambah stop, ubah, hapus (ada tombol *Urungkan*),
dan atur ulang urutan dengan menahan lalu menggeser ikon `≡`. Selama data
dimuat, halaman menampilkan indikator loading. Itinerary juga bisa dihapus
dari menu `⋮` di halaman detail trip.

### Data

- Disimpan **di memori** (`lib/data/itinerary_store.dart`), jadi kembali ke
  data contoh saat aplikasi dimuat ulang.
- Data contoh (`lib/data/sample_itineraries.dart`): Jawa Tengah (3 orang,
  11-19 Nov, total Rp 5.000.000: Transport 1.200.000, Penginapan 1.800.000,
  Makan 1.200.000, Aktivitas 800.000), Jawa Timur (1 orang), dan Bali (5 orang).
- Prakiraan cuaca masih **data contoh** (hari baru diberi perkiraan
  sederhana). Belum terhubung ke layanan cuaca.
- Untuk penyimpanan permanen, ganti isi `_load()` dan pemanggilan
  `notifyListeners()` di store dengan `shared_preferences` / database / API.

## Aset gambar (opsional)

Salin ke `assets/images/` dengan nama yang sama seperti di web:
`tripsy-logo.png`, `hero-travel.jpg`, `dest-bali.jpg`, `dest-raja-ampat.jpg`,
`dest-yogyakarta.jpg`, `dest-labuan-bajo.jpg`. Tanpa file ini, aplikasi tetap
jalan dengan placeholder.

## Catatan

- Warna ada di `lib/theme.dart` (`AppColors`); nilai `primary` adalah
  perkiraan, samakan dengan tema web Anda.
- Font serif memakai Georgia / Times New Roman (`serif()` di `lib/theme.dart`).
- Kartu destinasi di beranda menyalin tautan Google Maps ke clipboard.
- Rute `/explore` dan `/auth` masih halaman sementara.
- Menu navbar tengah hanya tampil di layar lebar (>= 768), sama seperti
  sebelumnya. Di layar sempit, Itinerary dapat dibuka dari footer beranda.

## Struktur

```
lib/
  main.dart                 rute + lokalisasi Indonesia
  theme.dart
  models/    itinerary.dart            Itinerary, ItineraryDay, Stop, Weather, StopCategory
  data/      itinerary_store.dart      penyimpanan di memori (ChangeNotifier)
             sample_itineraries.dart   data contoh
  utils/     formatters.dart           Rupiah, tanggal & jam bahasa Indonesia
  pages/     home_page, placeholder_page,
             itinerary_list_page, itinerary_form_page,
             itinerary_detail_page, day_detail_page
  widgets/   navbar, hero_section, destinations_section, features_section,
             footer, app_container, asset_photo, tripsy_logo, responsive_grid,
             itinerary_common, itinerary_card, budget_summary_card,
             stop_editor_sheet
```
=======
# TRIPSY
AI-Powered Travel Companion (Teknologi Bergerak, Kelompok 05)

- `app/`: aplikasi Flutter
- `backend/`: Supabase (skema SQL, Edge Function)
>>>>>>> origin/main
