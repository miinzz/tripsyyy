import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart' show supabase;
import '../models/user_profile.dart';
import 'profile_repository.dart';

/// Cache profil user yang sedang login agar `SiteNavbar` dan `ProfilePage`
/// selalu sinkron saat foto profil atau nama diperbarui.
class ProfileStore extends ChangeNotifier {
  ProfileStore._() {
    _authSub = supabase.auth.onAuthStateChange.listen((state) {
      final uid = state.session?.user.id;
      if (uid != _userId) _reset(uid);
    });
  }

  static final ProfileStore instance = ProfileStore._();

  // ignore: unused_field
  late final StreamSubscription<AuthState> _authSub;

  String? _userId = supabase.auth.currentUser?.id;
  UserProfile? _profile;
  Future<void>? _loading;
  bool _loaded = false;
  String? _error;

  UserProfile? get profile => _profile;
  bool get isLoaded => _loaded;
  String? get error => _error;

  Future<void> ensureLoaded() {
    if (_userId == null) return Future<void>.value();
    return _loading ??= Future<void>.microtask(_load);
  }

  Future<void> reload() {
    if (_userId == null) return Future<void>.value();
    _loading = Future<void>.microtask(_load);
    return _loading!;
  }

  void setProfile(UserProfile profile) {
    if (_userId != null && profile.id != _userId) return;
    _profile = profile;
    _loaded = true;
    _error = null;
    notifyListeners();
  }

  void _reset(String? uid) {
    _userId = uid;
    _profile = null;
    _loading = null;
    _loaded = uid == null;
    _error = null;
    notifyListeners();
    if (uid != null) ensureLoaded();
  }

  Future<void> _load() async {
    final targetUid = _userId;
    if (targetUid == null) {
      _profile = null;
      _loaded = true;
      _error = null;
      notifyListeners();
      return;
    }
    _error = null;
    try {
      final loaded = await profileRepository.getProfile();
      if (_userId != targetUid) return;
      _profile = loaded;
    } catch (e) {
      if (_userId != targetUid) return;
      _error = e.toString();
    }
    _loaded = true;
    notifyListeners();
  }
}
