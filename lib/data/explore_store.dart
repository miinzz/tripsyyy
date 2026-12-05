import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/explore_destination.dart';
import 'explore_destinations.dart';
import 'explore_repository.dart';

/// State menu Jelajahi & Beranda: destinasi pilihan, pencarian Wikipedia,
/// filter kategori, dan cache halaman detail. Rating diambil dari Supabase
/// lalu ditempelkan ke destinasi.
class ExploreStore extends ChangeNotifier {
  ExploreStore._();

  static final ExploreStore instance = ExploreStore._();

  final _wiki = wikipediaRepository;
  final _ratings = placeRatingsRepository;

  // ---- destinasi pilihan --------------------------------------------
  List<ExploreDestination> _featured = const [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  List<ExploreDestination> get featured => _featured;
  bool get isLoaded => _loaded;
  String? get error => _error;

  /// Memuat destinasi pilihan. Aman dipanggil berulang; [force] = ulang.
  Future<void> load({bool force = false}) async {
    if (_loading || (_loaded && !force)) return;
    _loading = true;
    _error = null;
    // Tidak notify sinkron: dipanggil dari initState (saat build).
    Future<void>.microtask(notifyListeners);
    try {
      _featured = await _withRatings(await _wiki.fetchFeatured(featuredPlaces));
      _loaded = true;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
    if (force) {
      _detailCache.clear();
      if (_query.isNotEmpty) unawaited(_runSearch(_query));
    }
  }

  // ---- kategori -------------------------------------------------------
  String? _category;
  String? get category => _category;

  void setCategory(String? value) {
    if (value == _category) return;
    _category = value;
    notifyListeners();
  }

  // ---- pencarian ------------------------------------------------------
  String _query = '';
  List<ExploreDestination> _results = const [];
  bool _searching = false;
  String? _searchError;
  Timer? _debounce;
  int _searchSeq = 0;

  String get query => _query;
  bool get isSearching => _query.isNotEmpty;
  bool get searchBusy => _searching;
  String? get searchError => _searchError;

  /// Dipanggil setiap kali teks pencarian berubah (pencarian dijalankan
  /// setelah user berhenti mengetik sebentar).
  void setQuery(String value) {
    final q = value.trim();
    if (q == _query) return;
    _query = q;
    _debounce?.cancel();
    if (q.isEmpty) {
      _searchSeq++;
      _results = const [];
      _searching = false;
      _searchError = null;
    } else {
      _searching = true;
      _searchError = null;
      _debounce = Timer(const Duration(milliseconds: 450), () => _runSearch(q));
    }
    notifyListeners();
  }

  Future<void> retrySearch() => _runSearch(_query);

  Future<void> _runSearch(String q) async {
    if (q.isEmpty) return;
    final seq = ++_searchSeq;
    _searching = true;
    _searchError = null;
    notifyListeners();
    try {
      final found = await _withRatings(await _wiki.search(q));
      if (seq != _searchSeq) return; // sudah ada pencarian yang lebih baru
      _results = found;
    } catch (e) {
      if (seq != _searchSeq) return;
      _searchError = e.toString();
      _results = const [];
    }
    _searching = false;
    notifyListeners();
  }

  /// Destinasi yang ditampilkan: hasil pencarian (bila sedang mencari)
  /// atau destinasi pilihan, lalu disaring kategori.
  List<ExploreDestination> get visible {
    final source = isSearching ? _results : _featured;
    final cat = _category;
    return cat == null ? source : [for (final d in source) if (d.category == cat) d];
  }

  // ---- detail ---------------------------------------------------------
  final _detailCache = <String, ExploreDestination>{};

  /// Data ringkas yang sudah ada (dari daftar), untuk ditampilkan selagi
  /// detail lengkap dimuat.
  ExploreDestination? summaryFor(String title) {
    final cached = _detailCache[title];
    if (cached != null) return cached;
    for (final d in [..._featured, ..._results]) {
      if (d.title == title) return d;
    }
    return null;
  }

  /// Detail lengkap (deskripsi, galeri). `null` bila artikel tidak ada.
  Future<ExploreDestination?> detail(String title) async {
    final cached = _detailCache[title];
    if (cached != null) return cached;
    final summary = summaryFor(title);
    final full = await _wiki.fetchDetail(title, category: summary?.category);
    if (full == null) return null;
    final withRating = (await _withRatings([full])).first;
    // Simpan dengan judul yang diminta & judul akhir (setelah redirect).
    _detailCache[title] = withRating;
    _detailCache[withRating.title] = withRating;
    return withRating;
  }

  // ---- rating ---------------------------------------------------------
  Future<void> refreshRating(int pageId) async {
    if (pageId <= 0) return;
    final ratings = await _ratings.fetch([pageId]);
    final entry = ratings[pageId];
    if (entry == null) return;
    final (avg, count) = entry;

    ExploreDestination apply(ExploreDestination d) => d.pageId == pageId
        ? d.copyWith(rating: avg, reviewCount: count)
        : d;

    _featured = [for (final d in _featured) apply(d)];
    _results = [for (final d in _results) apply(d)];
    _detailCache.updateAll((_, d) => apply(d));
    notifyListeners();
  }

  Future<List<ExploreDestination>> _withRatings(List<ExploreDestination> items) async {
    final ratings = await _ratings.fetch(items.map((d) => d.pageId));
    if (ratings.isEmpty) return items;
    return [
      for (final d in items)
        if (ratings[d.pageId] case (final avg, final count))
          d.copyWith(rating: avg, reviewCount: count)
        else
          d,
    ];
  }
}
