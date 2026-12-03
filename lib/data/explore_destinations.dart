/// Kategori destinasi Tripsy (dipakai untuk filter di Jelajahi).
const exploreCategories = ['Alam', 'Bahari', 'Gunung', 'Budaya', 'Kota'];

/// Satu destinasi pilihan: hanya JUDUL artikel Wikipedia + kategori.
/// Nama, deskripsi, foto, dan koordinat diambil langsung dari Wikipedia
/// saat aplikasi dibuka.
class FeaturedPlace {
  const FeaturedPlace(this.wikiTitle, this.category);

  /// Judul artikel di id.wikipedia.org (redirect diikuti otomatis).
  final String wikiTitle;
  final String category;
}

/// Destinasi pilihan untuk Beranda (urutan teratas) dan Jelajahi.
/// Tambah destinasi = tambah satu baris; pastikan judulnya ada di
/// https://id.wikipedia.org dan bukan halaman disambiguasi.
const featuredPlaces = <FeaturedPlace>[
  // 4 teratas tampil di Beranda
  FeaturedPlace('Candi Borobudur', 'Budaya'),
  FeaturedPlace('Kepulauan Raja Ampat', 'Bahari'),
  FeaturedPlace('Gunung Bromo', 'Gunung'),
  FeaturedPlace('Pulau Padar', 'Bahari'),

  FeaturedPlace('Ubud', 'Kota'),
  FeaturedPlace('Danau Toba', 'Alam'),
  FeaturedPlace('Candi Prambanan', 'Budaya'),
  FeaturedPlace('Taman Nasional Komodo', 'Alam'),
  FeaturedPlace('Kawah Ijen', 'Gunung'),
  FeaturedPlace('Pantai Kuta', 'Bahari'),
  FeaturedPlace('Jalan Malioboro', 'Kota'),
  FeaturedPlace('Tanah Lot', 'Budaya'),
  FeaturedPlace('Gunung Rinjani', 'Gunung'),
  FeaturedPlace('Nusa Penida', 'Bahari'),
  FeaturedPlace('Danau Kelimutu', 'Gunung'),
  FeaturedPlace('Keraton Yogyakarta', 'Budaya'),
  FeaturedPlace('Kepulauan Gili', 'Bahari'),
  FeaturedPlace('Lembah Harau', 'Alam'),
  FeaturedPlace('Kota Tua Jakarta', 'Kota'),
  FeaturedPlace('Gunung Semeru', 'Gunung'),
  FeaturedPlace('Pura Ulun Danu Bratan', 'Budaya'),
  FeaturedPlace('Kepulauan Derawan', 'Bahari'),
  FeaturedPlace('Air Terjun Tumpak Sewu', 'Alam'),
  FeaturedPlace('Kota Lama Semarang', 'Kota'),
  FeaturedPlace('Pantai Parangtritis', 'Bahari'),
  FeaturedPlace('Tana Toraja', 'Budaya'),
  FeaturedPlace('Taman Nasional Wakatobi', 'Alam'),
  FeaturedPlace('Pulau Weh', 'Bahari'),
  FeaturedPlace('Gunung Merapi', 'Gunung'),
  FeaturedPlace('Kota Bukittinggi', 'Kota'),
  FeaturedPlace('Danau Sentani', 'Alam'),
  FeaturedPlace('Pantai Tanjung Tinggi', 'Bahari'),
];
