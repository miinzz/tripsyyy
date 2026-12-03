class ExploreInfo {
  const ExploreInfo(this.label, this.value);

  final String label;
  final String value;
}

class ExploreDestination {
  const ExploreDestination({
    required this.category,
    required this.title,
    required this.subtitle,
    this.slugId = '',
    this.image = '',
    this.mapsUrl = '',
    this.description = '',
    this.photos = const [],
    this.details = const [],
  });

  factory ExploreDestination.fromJson(Map<String, dynamic> json) {
    String s(String key) => (json[key] ?? '').toString();

    final rawPhotos = json['photos'];
    final rawDetails = json['details'];

    return ExploreDestination(
      slugId: s('slug'),
      category: s('category'),
      title: s('title'),
      subtitle: s('subtitle'),
      image: s('image_url'),
      mapsUrl: s('maps_url'),
      description: s('description'),
      photos: rawPhotos is List
          ? [for (final p in rawPhotos) p.toString()]
          : const [],
      details: rawDetails is List
          ? [
              for (final d in rawDetails)
                if (d is Map)
                  ExploreInfo(
                    (d['label'] ?? '').toString(),
                    (d['value'] ?? '').toString(),
                  ),
            ]
          : const [],
    );
  }

  final String category;
  final String title;
  final String subtitle;

  final String slugId;

  final String image;

  final String mapsUrl;

  final String description;

  final List<String> photos;

  final List<ExploreInfo> details;

  String get slug {
    if (slugId.trim().isNotEmpty) return slugId.trim();
    final s = title
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return s.isEmpty ? 'destinasi' : s;
  }

  String get effectiveMapsUrl {
    final custom = mapsUrl.trim();
    if (custom.isNotEmpty) return custom;
    return 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeQueryComponent(title)}';
  }
}