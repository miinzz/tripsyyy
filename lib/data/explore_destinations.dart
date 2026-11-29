import '../models/explore_destination.dart';

/// DAFTAR KARTU MENU JELAJAHI.
///
/// Untuk menambah kartu, salin satu blok `ExploreDestination(...)` di bawah,
/// tempel sebelum tanda `];`, lalu ubah isinya. Urutan di sini = urutan tampil.
/// Setelah menyimpan, jalankan hot restart (tekan R besar) agar terbaca.
///
/// - image   : path aset ('assets/images/xxx.jpg') atau URL ('https://...').
///             Kosong = placeholder abu-abu.
/// - mapsUrl : tautan Google Maps. Boleh dikosongkan (dibuat otomatis dari
///             title).
///
/// Untuk menyambung ke backend nanti, cukup ganti isi daftar ini dengan hasil
/// pemanggilan API (lihat ExplorePage).
const exploreDestinations = <ExploreDestination>[
  ExploreDestination(
    category: 'Alam',
    title: 'Ubud, Bali',
    subtitle: 'Bali, Indonesia',
    image: 'assets/images/dest-bali.jpg',
    mapsUrl: 'https://www.google.com/maps/search/?api=1&query=Ubud+Bali',
  ),
  ExploreDestination(
    category: 'Bahari',
    title: 'Raja Ampat',
    subtitle: 'Papua Barat, Indonesia',
    image: 'assets/images/dest-raja-ampat.jpg',
    mapsUrl: 'https://www.google.com/maps/search/?api=1&query=Raja+Ampat',
  ),
  ExploreDestination(
    category: 'Budaya',
    title: 'Candi Borobudur',
    subtitle: 'Yogyakarta, Indonesia',
    image: 'assets/images/dest-yogyakarta.jpg',
    mapsUrl: 'https://www.google.com/maps/search/?api=1&query=Candi+Borobudur',
  ),
  ExploreDestination(
    category: 'Petualangan',
    title: 'Labuan Bajo',
    subtitle: 'NTT, Indonesia',
    image: 'assets/images/dest-labuan-bajo.jpg',
    mapsUrl: 'https://www.google.com/maps/search/?api=1&query=Labuan+Bajo',
  ),
  // Contoh kartu baru (hapus tanda // di setiap baris untuk mengaktifkan):
  // ExploreDestination(
  //   category: 'Alam',
  //   title: 'Gunung Bromo',
  //   subtitle: 'Jawa Timur, Indonesia',
  //   image: 'assets/images/dest-bromo.jpg',
  // ),
];