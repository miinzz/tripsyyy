/// Satu baris informasi pada bagian "Detail" (mis. Koordinat: -7.6, 110.2).
class ExploreInfo {
  const ExploreInfo(this.label, this.value);

  final String label;
  final String value;
}

/// Satu destinasi (kartu + halaman detail). Seluruh datanya berasal dari
/// artikel Wikipedia bahasa Indonesia, kecuali [rating] & [reviewCount]
/// yang dihitung dari tabel `place_reviews` di Supabase.
class ExploreDestination {
  const ExploreDestination({
    required this.pageId,
    required this.title,
    this.category = '',
    this.subtitle = '',
    this.image = '',
    this.description = '',
    this.photos = const [],
    this.latitude,
    this.longitude,
    this.wikipediaUrl = '',
    this.rating = 0,
    this.reviewCount = 0,
  });

  /// ID halaman Wikipedia (kunci ulasan di tabel `place_reviews`).
  final int pageId;

  /// Judul artikel Wikipedia, mis. "Gunung Bromo".
  final String title;

  /// Kategori Tripsy (Alam, Bahari, Gunung, Budaya, Kota). Bisa kosong.
  final String category;

  /// Deskripsi singkat Wikidata, mis. "gunung berapi di Indonesia".
  final String subtitle;

  /// Foto utama (URL thumbnail Wikimedia).
  final String image;

  /// Paragraf pembuka artikel (teks biasa).
  final String description;

  /// Foto tambahan dari artikel (diisi saat membuka halaman detail).
  final List<String> photos;

  final double? latitude;
  final double? longitude;

  /// Tautan artikel, wajib ditampilkan sebagai atribusi (CC BY-SA).
  final String wikipediaUrl;

  /// Rata-rata ulasan 0-5. [reviewCount] 0 = belum ada ulasan.
  final double rating;
  final int reviewCount;

  String get categoryLabel {
    final c = category.trim();
    return c.isEmpty ? c : c[0].toUpperCase() + c.substring(1);
  }

  /// Deskripsi singkat untuk kartu, mis. "Gunung berapi di Indonesia".
  String get subtitleLabel =>
      subtitle.isEmpty ? 'Destinasi wisata' : _capitalize(subtitle);

  /// Bagian alamat halaman detail: judul dengan spasi -> garis bawah,
  /// sama seperti URL Wikipedia ("Gunung_Bromo").
  String get slug => title.trim().replaceAll(' ', '_');

  /// Rute halaman detail (`/explore/<slug>`), sudah di-encode.
  String get route => '/explore/${Uri.encodeComponent(slug)}';

  /// Judul artikel dari [slug] (kebalikan dari [ExploreDestination.slug]).
  static String titleFromSlug(String slug) => slug.replaceAll('_', ' ').trim();

  /// Detail singkat yang bisa diturunkan dari data Wikipedia.
  List<ExploreInfo> get details => [
        if (latitude != null && longitude != null)
          ExploreInfo(
            'Koordinat',
            '${latitude!.toStringAsFixed(4)}, ${longitude!.toStringAsFixed(4)}',
          ),
      ];

  String get effectiveMapsUrl {
    final query = latitude != null && longitude != null
        ? '$latitude,$longitude'
        : title;
    return 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeQueryComponent(query)}';
  }

  ExploreDestination copyWith({
    String? category,
    String? image,
    String? description,
    List<String>? photos,
    double? rating,
    int? reviewCount,
  }) {
    return ExploreDestination(
      pageId: pageId,
      title: title,
      category: category ?? this.category,
      subtitle: subtitle,
      image: image ?? this.image,
      description: description ?? this.description,
      photos: photos ?? this.photos,
      latitude: latitude,
      longitude: longitude,
      wikipediaUrl: wikipediaUrl,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
    );
  }

  static String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
