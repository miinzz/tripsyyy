import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../main.dart' show supabase;
import '../models/explore_destination.dart';
import 'explore_destinations.dart';

/// Pesan error yang aman ditampilkan ke user.
class ExploreException implements Exception {
  const ExploreException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Data destinasi langsung dari Wikipedia bahasa Indonesia (tanpa database).
///
/// * MediaWiki Action API (`/w/api.php`) untuk daftar, pencarian, detail.
/// * REST API (`/api/rest_v1/page/media-list`) untuk galeri foto.
/// Keduanya mendukung CORS (`origin=*`), jadi bisa dipanggil dari web.
class WikipediaRepository {
  WikipediaRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _host = 'id.wikipedia.org';
  // Wikimedia meminta klien otomatis mengirim identitas. Di browser header
  // User-Agent tidak bisa diubah, jadi dipakai Api-User-Agent.
  static const _agent = 'TripsyApp/1.0 (student project)';
  static Map<String, String> get _headers =>
      kIsWeb ? const {'Api-User-Agent': _agent} : const {'User-Agent': _agent};

  static const _cardThumb = '500'; // ukuran thumbnail standar Wikimedia
  static const _detailThumb = '960';
  static const _maxPhotos = 8;

  // ---- HTTP ----------------------------------------------------------

  Future<Map<String, dynamic>> _get(Uri uri) async {
    final http.Response res;
    try {
      res = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const ExploreException(
        'Tidak bisa terhubung ke Wikipedia. Periksa koneksi internet.',
      );
    }
    if (res.statusCode != 200) {
      throw ExploreException('Wikipedia sedang bermasalah (HTTP ${res.statusCode}).');
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    if (data is! Map<String, dynamic>) {
      throw const ExploreException('Format data Wikipedia tidak dikenali.');
    }
    return data;
  }

  Future<Map<String, dynamic>> _query(Map<String, String> params) {
    return _get(Uri.https(_host, '/w/api.php', {
      'action': 'query',
      'format': 'json',
      'formatversion': '2',
      'origin': '*',
      'redirects': '1',
      ...params,
    }));
  }

  /// Properti untuk kartu: foto, deskripsi singkat, koordinat, URL.
  static const _cardProps = {
    'prop': 'pageimages|description|coordinates|info',
    'piprop': 'thumbnail',
    'pithumbsize': _cardThumb,
    'pilimit': 'max',
    'colimit': 'max',
    'inprop': 'url',
  };

  // ---- daftar pilihan ------------------------------------------------

  /// Mengambil destinasi pilihan sesuai urutan [places] (maks. 50 per
  /// permintaan, jadi dibagi beberapa permintaan bila perlu).
  Future<List<ExploreDestination>> fetchFeatured(List<FeaturedPlace> places) async {
    final result = <ExploreDestination>[];
    for (var i = 0; i < places.length; i += 50) {
      final chunk = places.sublist(i, i + 50 > places.length ? places.length : i + 50);
      final data = await _query({
        ..._cardProps,
        'titles': chunk.map((p) => p.wikiTitle).join('|'),
      });
      final q = (data['query'] as Map?) ?? const {};

      // judul asli -> judul akhir (setelah normalisasi & redirect)
      String resolve(String title) {
        var t = title;
        for (final key in ['normalized', 'redirects']) {
          for (final r in (q[key] as List?) ?? const []) {
            if (r is Map && r['from'] == t) t = r['to'] as String;
          }
        }
        return t;
      }

      final pages = {
        for (final p in (q['pages'] as List?) ?? const [])
          if (p is Map<String, dynamic> && p['missing'] != true) p['title']: p,
      };
      for (final place in chunk) {
        final page = pages[resolve(place.wikiTitle)];
        if (page != null) {
          result.add(_fromPage(page, category: place.category));
        }
      }
    }
    return result;
  }

  // ---- pencarian -----------------------------------------------------

  /// Cari artikel Wikipedia, lalu saring hanya yang berupa tempat wisata
  /// (dilihat dari deskripsi Wikidata, mis. "pantai di Indonesia").
  Future<List<ExploreDestination>> search(String query) async {
    final text = query.trim();
    if (text.isEmpty) return const [];
    final data = await _query({
      ..._cardProps,
      'generator': 'search',
      'gsrsearch': text,
      'gsrnamespace': '0',
      'gsrlimit': '50',
    });
    final pages = [
      for (final p in ((data['query'] as Map?)?['pages'] as List?) ?? const [])
        if (p is Map<String, dynamic>) p,
    ]..sort((a, b) => ((a['index'] ?? 0) as int).compareTo((b['index'] ?? 0) as int));

    return [
      for (final p in pages)
        if (categorize(p['description'] as String?, p['title'] as String? ?? '')
            case final category?)
          _fromPage(p, category: category),
    ];
  }

  // ---- detail --------------------------------------------------------

  /// Detail satu artikel: paragraf pembuka lengkap, foto besar, galeri.
  /// `null` bila artikel tidak ada.
  Future<ExploreDestination?> fetchDetail(String title, {String? category}) async {
    final data = await _query({
      ..._cardProps,
      'prop': '${_cardProps['prop']}|extracts',
      'pithumbsize': _detailThumb,
      'exintro': '1',
      'explaintext': '1',
      'titles': title,
    });
    final pages = ((data['query'] as Map?)?['pages'] as List?) ?? const [];
    if (pages.isEmpty) return null;
    final page = pages.first as Map<String, dynamic>;
    if (page['missing'] == true || page['invalid'] == true) return null;

    final desc = page['description'] as String?;
    final d = _fromPage(
      page,
      category: category ?? categorize(desc, page['title'] as String) ?? '',
    );
    final photos = await _galleryPhotos(d.title, skip: d.image)
        .catchError((Object _) => <String>[]);
    return d.copyWith(photos: photos);
  }

  Future<List<String>> _galleryPhotos(String title, {String? skip}) async {
    final data = await _get(Uri.https(
      _host,
      '/api/rest_v1/page/media-list/${Uri.encodeComponent(title.replaceAll(' ', '_'))}',
    ));
    final seen = <String>{if (skip != null && skip.isNotEmpty) _fileKey(skip)};
    final photos = <String>[];
    for (final item in (data['items'] as List?) ?? const []) {
      if (photos.length >= _maxPhotos) break;
      if (item is! Map || item['type'] != 'image') continue;
      if (item['showInGallery'] == false) continue;
      final srcset = item['srcset'];
      final src = srcset is List && srcset.isNotEmpty && srcset.first is Map
          ? srcset.first['src'] as String?
          : null;
      // Lewati peta, logo, ikon (umumnya SVG / GIF).
      if (src == null || RegExp(r'\.(svg|gif)(\.png)?(\?|$)', caseSensitive: false).hasMatch(src)) {
        continue;
      }
      if (!seen.add(_fileKey(src))) continue;
      photos.add(_cleanUrl(src));
    }
    return photos;
  }

  // ---- konversi ------------------------------------------------------

  static String _cleanUrl(String url) =>
      (url.startsWith('//') ? 'https:$url' : url).split('?').first;

  /// Nama file Commons dari URL thumbnail (untuk mendeteksi foto ganda).
  static String _fileKey(String url) {
    final m = RegExp(r'/commons/(?:thumb/)?[0-9a-f]/[0-9a-f]{2}/([^/]+)')
        .firstMatch(_cleanUrl(url));
    return (m?.group(1) ?? url).toLowerCase();
  }

  /// Buang karakter tak terlihat yang kadang ada di deskripsi Wikidata
  /// (mis. U+3164 "ㅤ", zero-width space).
  static String _cleanText(String? s) => (s ?? '')
      .replaceAll(RegExp('[ㅤ​-‏⁠﻿]'), '')
      .trim();

  static ExploreDestination _fromPage(Map<String, dynamic> p, {required String category}) {
    final thumb = p['thumbnail'];
    final coords = p['coordinates'];
    final c = coords is List && coords.isNotEmpty ? coords.first as Map : null;
    final title = p['title'] as String;
    return ExploreDestination(
      pageId: (p['pageid'] as num).toInt(),
      title: title,
      category: category,
      subtitle: _cleanText(p['description'] as String?),
      image: thumb is Map && thumb['source'] is String
          ? _cleanUrl(thumb['source'] as String)
          : '',
      description: ((p['extract'] as String?) ?? '').trim(),
      latitude: (c?['lat'] as num?)?.toDouble(),
      longitude: (c?['lon'] as num?)?.toDouble(),
      wikipediaUrl: (p['fullurl'] as String?) ??
          'https://$_host/wiki/${Uri.encodeComponent(title.replaceAll(' ', '_'))}',
    );
  }

  // ---- kategori ------------------------------------------------------

  /// Kata awal deskripsi Wikidata -> kategori Tripsy.
  static const _categoryPrefixes = <String, List<String>>{
    'Bahari': ['pantai', 'pulau', 'kepulauan', 'teluk', 'selat', 'taman laut',
        'gili', 'nusa', 'tanjung', 'atol', 'laguna', 'terumbu karang', 'resor'],
    'Gunung': ['gunung', 'kawah', 'bukit', 'puncak', 'pegunungan', 'stratovolkano',
        'kaldera', 'gunung berapi', 'gletser'],
    'Alam': ['danau', 'air terjun', 'taman nasional', 'lembah', 'gua', 'goa',
        'hutan', 'sungai', 'ngarai', 'cagar alam', 'kebun raya', 'taman botani',
        'savana', 'sabana', 'ranu', 'telaga', 'sawah', 'mata air', 'suaka',
        'taman reservasi', 'cagar biosfer', 'gurun', 'tebing', 'fjord',
        'kebun binatang', 'akuarium', 'taman safari'],
    'Budaya': ['candi', 'pura', 'masjid', 'gereja', 'katedral', 'basilika',
        'kuil', 'bangunan kuil', 'bangunan istana', 'keraton', 'kraton', 'istana',
        'kastil', 'puri', 'benteng', 'museum', 'galeri seni', 'monumen', 'situs',
        'makam', 'mausoleum', 'klenteng', 'kelenteng', 'vihara', 'wihara', 'biara',
        'pagoda', 'stupa', 'piramida', 'reruntuhan', 'kota kuno', 'rumah adat',
        'desa adat', 'tugu', 'patung', 'menara', 'markah tanah', 'tengara',
        'warisan dunia', 'kompleks candi', 'jembatan', 'opera', 'gedung opera',
        'pencakar langit', 'tembok'],
    'Kota': ['kota', 'ibu kota', 'negara', 'negara kota', 'kabupaten', 'provinsi',
        'prefektur', 'negara bagian', 'desa', 'kawasan', 'distrik', 'jalan wisata',
        'jalan', 'alun-alun', 'lapangan', 'pasar', 'taman kota', 'taman hiburan',
        'taman bermain', 'kecamatan', 'kelurahan', 'tempat wisata', 'objek wisata',
        'destinasi wisata'],
  };

  /// Awalan yang mirip nama tempat tapi bukan tempat wisata.
  static const _notPlaces = [
    'jalan cerita', 'negara bagian fiksi', 'kota fiksi', 'pulau fiksi',
  ];

  /// "Situs" hanya dihitung tempat bila situs sejarah / warisan, bukan
  /// "situs web" atau "situs belanja online".
  static const _heritageSites = [
    'situs warisan', 'situs sejarah', 'situs arkeologi', 'situs purbakala',
    'situs megalitikum', 'situs cagar budaya', 'situs prasejarah',
  ];

  static String? _matchPrefix(String subject) {
    for (final entry in _categoryPrefixes.entries) {
      for (final prefix in entry.value) {
        if (subject == prefix || subject.startsWith('$prefix ')) return entry.key;
      }
    }
    return null;
  }

  /// Kategori dari deskripsi (atau judul bila deskripsi kosong).
  /// `null` = bukan tempat wisata (mis. bahasa, kereta api, peristiwa).
  static String? categorize(String? description, String title) {
    var d = _cleanText(description).toLowerCase();
    if (d.isNotEmpty) {
      if (d.contains('disambiguasi')) return null;
      if (_notPlaces.any((x) => d.startsWith(x))) return null;
      if (d.startsWith('situs ') && !_heritageSites.any(d.startsWith)) return null;
      d = d.replaceFirst(RegExp(r'^salah satu\s+'), '');
      return _matchPrefix(d);
    }

    // Tanpa deskripsi: pakai judul, tapi hanya bila setelah kata jenis
    // tempat ada nama diri berhuruf kapital ("Pantai Kedungu", "Menara
    // Keagungan"), bukan artikel umum ("Menara", "Menara kisi").
    final t = title.trim();
    final category = _matchPrefix(t.toLowerCase());
    if (category == null) return null;
    final words = t.split(RegExp(r'\s+'));
    final nameStart = words.indexWhere(
      (w) => w.isNotEmpty && !_isPrefixWord(w.toLowerCase()),
    );
    if (nameStart <= 0) return null;
    final first = words[nameStart];
    return first[0] == first[0].toUpperCase() &&
            first[0] != first[0].toLowerCase()
        ? category
        : null;
  }

  /// Kata yang menjadi bagian awalan jenis tempat (mis. "taman", "nasional").
  static bool _isPrefixWord(String w) => _categoryPrefixes.values
      .any((list) => list.any((p) => p.split(' ').contains(w)));
}

/// Ditampilkan/ditangani ketika user sudah pernah memberi rating untuk destinasi.
class AlreadyRatedException implements Exception {
  const AlreadyRatedException();
}

/// Ringkasan rating & pengiriman rating dari Supabase (`place_reviews` /
/// RPC `place_ratings`). Satu-satunya data destinasi yang disimpan di database
/// Tripsy adalah rating/ulasan user.
class PlaceRatingsRepository {
  static const _wikiLang = 'id';

  /// pageId -> (rata-rata, jumlah ulasan). Gagal = map kosong (rating
  /// bersifat tambahan, halaman tetap tampil tanpa rating).
  Future<Map<int, (double, int)>> fetch(Iterable<int> pageIds) async {
    final ids = pageIds.toSet().toList();
    if (ids.isEmpty) return const {};
    try {
      final rows = await supabase
          .rpc('place_ratings', params: {'p_page_ids': ids})
          .timeout(const Duration(seconds: 10));
      return {
        for (final r in (rows as List).cast<Map<String, dynamic>>())
          (r['wiki_page_id'] as num).toInt(): (
            num.tryParse('${r['rating_avg']}')?.toDouble() ?? 0,
            (r['review_count'] as num?)?.toInt() ?? 0,
          ),
      };
    } catch (_) {
      return const {};
    }
  }

  /// Mengambil rating (1-5) yang sudah diberikan user saat ini untuk [pageId],
  /// atau `null` jika belum login / belum pernah memberi rating.
  Future<int?> fetchUserRating(int pageId) async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null || pageId <= 0) return null;
    final row = await supabase
        .from('place_reviews')
        .select('rating')
        .eq('wiki_lang', _wikiLang)
        .eq('wiki_page_id', pageId)
        .eq('user_id', uid)
        .maybeSingle()
        .timeout(const Duration(seconds: 10));
    if (row == null) return null;
    return (row['rating'] as num?)?.toInt();
  }

  /// Menyimpan rating baru (sekali kirim, tidak dapat diubah setelah tersimpan).
  Future<void> submitRating({
    required int pageId,
    required String title,
    required int rating,
  }) async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      throw const ExploreException(
        'Silakan masuk terlebih dahulu untuk memberi rating.',
      );
    }
    if (pageId <= 0 || rating < 1 || rating > 5) {
      throw const ExploreException('Pilih rating antara 1 sampai 5 bintang.');
    }
    final trimmedTitle = title.trim();
    final safeTitle = trimmedTitle.isEmpty
        ? 'Destinasi'
        : (trimmedTitle.length > 300
            ? trimmedTitle.substring(0, 300)
            : trimmedTitle);

    try {
      await supabase.from('place_reviews').insert({
        'wiki_lang': _wikiLang,
        'wiki_page_id': pageId,
        'wiki_title': safeTitle,
        'user_id': user.id,
        'rating': rating,
      }).timeout(const Duration(seconds: 10));
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const AlreadyRatedException();
      }
      throw const ExploreException('Gagal menyimpan rating. Coba lagi.');
    } catch (_) {
      throw const ExploreException(
        'Tidak dapat menyimpan rating. Periksa koneksi internet.',
      );
    }
  }
}

final wikipediaRepository = WikipediaRepository();
final placeRatingsRepository = PlaceRatingsRepository();
