/// Satu kartu destinasi pada menu Jelajahi.
class ExploreDestination {
  const ExploreDestination({
    required this.category,
    required this.title,
    required this.subtitle,
    this.image = '',
    this.mapsUrl = '',
  });

  final String category;
  final String title;
  final String subtitle;

  /// Path aset (`assets/images/...`) atau URL gambar (`https://...`).
  /// Kosong = tampil placeholder.
  final String image;

  /// Tautan Google Maps. Kosong = dibuat otomatis dari [title].
  final String mapsUrl;

  String get effectiveMapsUrl {
    final custom = mapsUrl.trim();
    if (custom.isNotEmpty) return custom;
    return 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeQueryComponent(title)}';
  }
}