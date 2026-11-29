import 'package:flutter/foundation.dart';

import '../models/itinerary.dart';
import '../utils/formatters.dart';
import 'sample_itineraries.dart';

/// Penyimpanan itinerary di memori (tanpa paket tambahan).
/// Data kembali ke contoh awal saat aplikasi dimuat ulang. Untuk penyimpanan
/// permanen, ganti isi `_load()` dan setiap `notifyListeners()` dengan
/// shared_preferences / database / API.
class ItineraryStore extends ChangeNotifier {
  ItineraryStore._();

  static final ItineraryStore instance = ItineraryStore._();

  final List<Itinerary> _items = [];
  bool _loaded = false;
  Future<void>? _loading;
  int _seq = 0;

  bool get isLoaded => _loaded;

  /// Memuat data sekali saja. Jeda singkat meniru pemanggilan ke server,
  /// sehingga halaman menampilkan indikator loading.
  Future<void> ensureLoaded() => _loading ??= _load();

  Future<void> _load() async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _items
      ..clear()
      ..addAll(buildSampleItineraries());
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

  String newId(String prefix) {
    _seq++;
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(16);
    return '$prefix$stamp$_seq';
  }

  // ---- Itinerary ----

  void add(Itinerary trip) {
    _items.add(trip);
    notifyListeners();
  }

  /// Panggil setelah mengubah field sebuah itinerary.
  void update(Itinerary trip) => notifyListeners();

  void remove(String id) {
    _items.removeWhere((t) => t.id == id);
    notifyListeners();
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
  }

  /// Mengganti stop dengan id yang sama (posisi tetap).
  void replaceStop(ItineraryDay day, Stop stop) {
    final index = day.stops.indexWhere((s) => s.id == stop.id);
    if (index == -1) return;
    day.stops[index] = stop;
    notifyListeners();
  }

  /// Mengembalikan posisi stop yang dihapus (untuk fitur urungkan).
  int removeStop(ItineraryDay day, Stop stop) {
    final index = day.stops.indexWhere((s) => s.id == stop.id);
    if (index == -1) return day.stops.length;
    day.stops.removeAt(index);
    notifyListeners();
    return index;
  }

  void insertStop(ItineraryDay day, int index, Stop stop) {
    final safeIndex = index < 0
        ? 0
        : (index > day.stops.length ? day.stops.length : index);
    day.stops.insert(safeIndex, stop);
    notifyListeners();
  }

  /// Dipakai langsung oleh `ReorderableListView.onReorder`.
  void reorderStops(ItineraryDay day, int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    final stop = day.stops.removeAt(oldIndex);
    day.stops.insert(newIndex, stop);
    notifyListeners();
  }
}
