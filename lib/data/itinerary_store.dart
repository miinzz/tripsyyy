import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart' show supabase, appMessengerKey;
import '../models/itinerary.dart';
import '../utils/formatters.dart';
import 'itinerary_db.dart';

/// Penyimpanan itinerary milik user yang sedang login, tersimpan di Supabase.
///
/// API-nya sinkron seperti versi di memori: setiap perubahan langsung tampil
/// di layar, lalu disimpan ke database di belakang layar (ditunda sebentar
/// agar beberapa perubahan beruntun cukup disimpan sekali). Data dimuat ulang
/// otomatis saat user masuk / keluar.
class ItineraryStore extends ChangeNotifier {
  ItineraryStore._() {
    _authSub = supabase.auth.onAuthStateChange.listen((state) {
      final uid = state.session?.user.id;
      if (uid != _userId) _reset(uid);
    });
  }

  static final ItineraryStore instance = ItineraryStore._();

  static const _saveDelay = Duration(milliseconds: 700);

  // ignore: unused_field
  late final StreamSubscription<AuthState> _authSub;
  final List<Itinerary> _items = [];
  final Map<String, Timer> _pendingSaves = {};
  Future<void> _saveChain = Future<void>.value();

  String? _userId = supabase.auth.currentUser?.id;
  bool _loaded = false;
  Future<void>? _loading;
  String? _loadError;

  bool get isLoaded => _loaded;

  /// Pesan error terakhir saat memuat (null bila berhasil).
  String? get loadError => _loadError;

  /// Memuat data sekali saja (dipanggil oleh StoreGate).
  Future<void> ensureLoaded() => _loading ??= _load();

  /// Muat ulang dari server (mis. setelah AI membuat itinerary baru).
  Future<void> reload() {
    _loading = _load();
    return _loading!;
  }

  void _reset(String? uid) {
    for (final t in _pendingSaves.values) {
      t.cancel();
    }
    _pendingSaves.clear();
    _userId = uid;
    _items.clear();
    _loaded = false;
    _loading = null;
    notifyListeners();
    ensureLoaded();
  }

  Future<void> _load() async {
    _loadError = null;
    if (_userId == null) {
      _items.clear();
      _loaded = true;
      notifyListeners();
      return;
    }
    try {
      final rows = await supabase
          .from('itineraries')
          .select(itinerarySelect)
          .order('created_at');
      _items
        ..clear()
        ..addAll(rows.map(itineraryFromRow));
    } catch (e) {
      debugPrint('Gagal memuat itinerary: $e');
      _loadError = 'Gagal memuat itinerary. Periksa koneksi lalu coba lagi.';
    }
    _loaded = true;
    notifyListeners();
  }

  /// Urut berdasarkan tanggal berangkat.
  List<Itinerary> get items {
    final list = [..._items];
    list.sort((a, b) => a.startDate.compareTo(b.startDate));
    return list;
  }

  Itinerary? byId(String id) {
    for (final t in _items) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// ID baru (UUID) untuk itinerary maupun stop. [prefix] diabaikan, tetap
  /// diterima agar pemanggil lama tidak perlu diubah.
  String newId([String prefix = '']) => newUuid();

  // ---- penyimpanan ke Supabase ------------------------------------------

  Itinerary? _tripOfDay(ItineraryDay day) {
    for (final t in _items) {
      if (t.days.contains(day)) return t;
    }
    return null;
  }

  /// Menjadwalkan penyimpanan [trip]. Perubahan beruntun digabung.
  void _scheduleSave(Itinerary? trip) {
    if (trip == null) return;
    _pendingSaves.remove(trip.id)?.cancel();
    _pendingSaves[trip.id] = Timer(_saveDelay, () {
      _pendingSaves.remove(trip.id);
      // Diserialkan agar urutan simpan tidak saling mendahului.
      _saveChain = _saveChain.then((_) => _save(trip));
    });
  }

  Future<void> _save(Itinerary trip) async {
    if (!_items.contains(trip)) return; // sudah dihapus
    try {
      await supabase.rpc('save_itinerary', params: {'p': itineraryToRpc(trip)});
    } catch (e) {
      debugPrint('Gagal menyimpan itinerary: $e');
      _showError('Gagal menyimpan "${trip.destination}". Perubahan terakhir '
          'mungkin belum tersimpan.');
    }
  }

  void _showError(String message) {
    appMessengerKey.currentState?.showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Colors.red.shade700,
    ));
  }

  // ---- Itinerary ----

  void add(Itinerary trip) {
    _items.add(trip);
    notifyListeners();
    _scheduleSave(trip);
  }

  /// Panggil setelah mengubah field sebuah itinerary.
  void update(Itinerary trip) {
    notifyListeners();
    _scheduleSave(trip);
  }

  void remove(String id) {
    _pendingSaves.remove(id)?.cancel();
    final removed = byId(id);
    _items.removeWhere((t) => t.id == id);
    notifyListeners();
    _saveChain = _saveChain.then((_) async {
      try {
        await supabase.from('itineraries').delete().eq('id', id);
      } catch (e) {
        debugPrint('Gagal menghapus itinerary: $e');
        if (removed != null) {
          _items.add(removed);
          notifyListeners();
        }
        _showError('Gagal menghapus itinerary. Coba lagi.');
      }
    });
  }

  // ---- Stop ----

  /// Menyisipkan stop sesuai urutan jam. Tanpa jam: ditaruh di akhir.
  void addStop(ItineraryDay day, Stop stop) {
    final time = stop.time;
    var index = day.stops.length;
    if (time != null) {
      final minutes = timeToMinutes(time);
      for (var i = 0; i < day.stops.length; i++) {
        final other = day.stops[i].time;
        if (other != null && timeToMinutes(other) > minutes) {
          index = i;
          break;
        }
      }
    }
    day.stops.insert(index, stop);
    notifyListeners();
    _scheduleSave(_tripOfDay(day));
  }

  /// Mengganti stop dengan id yang sama (posisi tetap).
  void replaceStop(ItineraryDay day, Stop stop) {
    final index = day.stops.indexWhere((s) => s.id == stop.id);
    if (index == -1) return;
    day.stops[index] = stop;
    notifyListeners();
    _scheduleSave(_tripOfDay(day));
  }

  /// Mengembalikan posisi stop yang dihapus (untuk fitur urungkan).
  int removeStop(ItineraryDay day, Stop stop) {
    final index = day.stops.indexWhere((s) => s.id == stop.id);
    if (index == -1) return day.stops.length;
    day.stops.removeAt(index);
    notifyListeners();
    _scheduleSave(_tripOfDay(day));
    return index;
  }

  void insertStop(ItineraryDay day, int index, Stop stop) {
    final safeIndex = index < 0
        ? 0
        : (index > day.stops.length ? day.stops.length : index);
    day.stops.insert(safeIndex, stop);
    notifyListeners();
    _scheduleSave(_tripOfDay(day));
  }

  /// Dipakai langsung oleh `ReorderableListView.onReorder`.
  void reorderStops(ItineraryDay day, int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    final stop = day.stops.removeAt(oldIndex);
    day.stops.insert(newIndex, stop);
    notifyListeners();
    _scheduleSave(_tripOfDay(day));
  }
}
