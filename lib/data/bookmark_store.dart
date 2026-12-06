import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart' show supabase, appMessengerKey;
import '../models/explore_destination.dart';
import 'explore_repository.dart';

/// Hasil menekan tombol bookmark.
enum BookmarkResult { added, removed, needLogin, busy, failed }

/// Daftar destinasi yang disimpan user (tabel `place_bookmarks`).
///
/// Pembaruan bersifat optimistis: ikon langsung berubah, lalu dikembalikan
/// bila penyimpanan ke Supabase gagal.
class BookmarkStore extends ChangeNotifier {
  BookmarkStore._() {
    _authSub = supabase.auth.onAuthStateChange.listen((state) {
      final uid = state.session?.user.id;
      if (uid != _userId) _reset(uid);
    });
  }

  static final BookmarkStore instance = BookmarkStore._();

  static const _wikiLang = 'id';

  // ignore: unused_field
  late final StreamSubscription<AuthState> _authSub;

  String? _userId = supabase.auth.currentUser?.id;
  final List<ExploreDestination> _items = []; // terbaru di atas
  final Set<int> _busy = {};
  Future<void>? _loading;
  bool _loaded = false;
  String? _error;

  bool get isLoggedIn => supabase.auth.currentUser != null;
  bool get isLoaded => _loaded;
  String? get error => _error;
  List<ExploreDestination> get items => List.unmodifiable(_items);
  int get count => _items.length;

  bool isBookmarked(int pageId) => _items.any((d) => d.pageId == pageId);
  bool isBusy(int pageId) => _busy.contains(pageId);

  /// Aman dipanggil berulang (mis. dari banyak kartu sekaligus).
  Future<void> ensureLoaded() =>
      _loading ??= Future<void>.microtask(_load);

  Future<void> reload() {
    _loading = Future<void>.microtask(_load);
    return _loading!;
  }

  void _reset(String? uid) {
    _userId = uid;
    _items.clear();
    _busy.clear();
    _loaded = false;
    _loading = null;
    _error = null;
    notifyListeners();
    if (uid != null) ensureLoaded();
  }

  Future<void> _load() async {
    _error = null;
    if (_userId == null) {
      _items.clear();
      _loaded = true;
      notifyListeners();
      return;
    }
    try {
      final rows = await supabase
          .from('place_bookmarks')
          .select('wiki_page_id, wiki_title, subtitle, image_url, category')
          .eq('wiki_lang', _wikiLang)
          .order('created_at', ascending: false);

      var list = [
        for (final r in rows)
          ExploreDestination(
            pageId: (r['wiki_page_id'] as num).toInt(),
            title: (r['wiki_title'] ?? '').toString(),
            subtitle: (r['subtitle'] ?? '').toString(),
            image: (r['image_url'] ?? '').toString(),
            category: (r['category'] ?? '').toString(),
          ),
      ];

      // Rating bersifat tambahan: gagal = tampil tanpa rating.
      final ratings = await placeRatingsRepository.fetch(list.map((d) => d.pageId));
      if (ratings.isNotEmpty) {
        list = [
          for (final d in list)
            if (ratings[d.pageId] case (final avg, final count))
              d.copyWith(rating: avg, reviewCount: count)
            else
              d,
        ];
      }

      _items
        ..clear()
        ..addAll(list);
    } catch (e) {
      debugPrint('Gagal memuat bookmark: $e');
      _error = 'Gagal memuat destinasi tersimpan. Periksa koneksi lalu coba lagi.';
    }
    _loaded = true;
    notifyListeners();
  }

  /// Simpan bila belum disimpan, hapus bila sudah.
  Future<BookmarkResult> toggle(ExploreDestination d) async {
    final user = supabase.auth.currentUser;
    if (user == null) return BookmarkResult.needLogin;
    if (d.pageId <= 0) return BookmarkResult.failed;
    if (_busy.contains(d.pageId)) return BookmarkResult.busy;

    _busy.add(d.pageId);
    final wasSaved = isBookmarked(d.pageId);
    final previous = List<ExploreDestination>.of(_items);

    // Optimistis: ubah tampilan dulu.
    if (wasSaved) {
      _items.removeWhere((x) => x.pageId == d.pageId);
    } else {
      _items.insert(0, d);
    }
    notifyListeners();

    try {
      if (wasSaved) {
        await supabase
            .from('place_bookmarks')
            .delete()
            .eq('user_id', user.id)
            .eq('wiki_lang', _wikiLang)
            .eq('wiki_page_id', d.pageId);
      } else {
        await supabase.from('place_bookmarks').insert({
          'user_id': user.id,
          'wiki_lang': _wikiLang,
          'wiki_page_id': d.pageId,
          'wiki_title': _cut(d.title, 300) ?? 'Destinasi',
          'subtitle': _cut(d.subtitle, 300),
          'image_url': d.image.length <= 1000 ? _cut(d.image, 1000) : null,
          'category': _cut(d.category, 40),
        });
      }
      return wasSaved ? BookmarkResult.removed : BookmarkResult.added;
    } on PostgrestException catch (e) {
      // 23505 = sudah ada (mis. disimpan dari perangkat lain): anggap berhasil.
      if (!wasSaved && e.code == '23505') return BookmarkResult.added;
      return _rollback(previous);
    } catch (_) {
      return _rollback(previous);
    } finally {
      _busy.remove(d.pageId);
      notifyListeners();
    }
  }

  BookmarkResult _rollback(List<ExploreDestination> previous) {
    _items
      ..clear()
      ..addAll(previous);
    appMessengerKey.currentState?.showSnackBar(SnackBar(
      content: const Text('Gagal memperbarui destinasi tersimpan. Coba lagi.'),
      backgroundColor: Colors.red.shade700,
    ));
    return BookmarkResult.failed;
  }

  static String? _cut(String s, int max) {
    final t = s.trim();
    if (t.isEmpty) return null;
    return t.length <= max ? t : t.substring(0, max);
  }
}
