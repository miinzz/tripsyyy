import 'package:flutter/foundation.dart';

import '../models/explore_destination.dart';
import 'explore_repository.dart';

class ExploreStore extends ChangeNotifier {
  ExploreStore._();

  static final ExploreStore instance = ExploreStore._();

  List<ExploreDestination> _items = const [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  List<ExploreDestination> get items => _items;
  bool get isLoaded => _loaded;
  String? get error => _error;

  Future<void> load({bool force = false}) async {
    if (_loading || (_loaded && !force)) return;
    _loading = true;
    _error = null;
    Future<void>.microtask(notifyListeners);

    try {
      _items = await exploreRepository.fetchAll();
      _loaded = true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  ExploreDestination? bySlug(String slug) {
    for (final d in _items) {
      if (d.slug == slug) return d;
    }
    return null;
  }
}