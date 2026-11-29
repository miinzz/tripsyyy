import 'dart:math';

import 'package:flutter/material.dart';

import '../models/itinerary.dart';

/// Konversi antara model [Itinerary] dan tabel Supabase:
/// itineraries, itinerary_preferences, itinerary_days, itinerary_day_items.

/// Kolom yang diambil saat memuat (satu query, bertingkat).
const itinerarySelect = '''
  id, trip_name, budget, ai_generated, created_at,
  itinerary_preferences ( destination, start_date, end_date,
                          travel_purpose, people_count ),
  itinerary_days ( trip_date, sort_order, weather_summary,
    itinerary_day_items ( id, time_slot, activity, category, description,
                          estimated_cost, sort_order ) )
''';

/// UUID v4 acak (dipakai sebagai id itinerary & stop sebelum disimpan).
String newUuid() {
  final rnd = Random.secure();
  final b = List<int>.generate(16, (_) => rnd.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

// ---- kategori -----------------------------------------------------------

String categoryToDb(StopCategory c) =>
    c == StopCategory.lodging ? 'accommodation' : c.name;

StopCategory categoryFromDb(String? v) {
  switch (v) {
    case 'transport':
      return StopCategory.transport;
    case 'accommodation':
      return StopCategory.lodging;
    case 'food':
      return StopCategory.food;
    default:
      return StopCategory.activity;
  }
}

// ---- tanggal & jam ------------------------------------------------------

String _date(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}';
}

DateTime _parseDate(Object? v) {
  final d = DateTime.parse(v as String);
  return DateTime(d.year, d.month, d.day);
}

String? _time(TimeOfDay? t) => t == null
    ? null
    : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

TimeOfDay? _parseTime(Object? v) {
  final m = RegExp(r'^(\d{1,2})[:.](\d{2})').firstMatch((v ?? '').toString());
  if (m == null) return null;
  final h = int.parse(m.group(1)!), min = int.parse(m.group(2)!);
  if (h > 23 || min > 59) return null;
  return TimeOfDay(hour: h, minute: min);
}

// ---- cuaca ("28° Cerah") ------------------------------------------------

Weather _parseWeather(Object? v, DateTime date) {
  final m = RegExp(r'^(-?\d+)°\s*(.+)$').firstMatch((v ?? '').toString());
  if (m == null) return Weather.estimate(date);
  return Weather(int.parse(m.group(1)!), m.group(2)!);
}

int _int(Object? v) => v == null ? 0 : (num.tryParse(v.toString()) ?? 0).round();

// ---- model -> JSON untuk RPC save_itinerary -----------------------------

Map<String, dynamic> itineraryToRpc(Itinerary t, {bool aiGenerated = false}) {
  return {
    'id': t.id,
    'trip_name': t.destination,
    'budget': t.budget,
    'ai_generated': aiGenerated,
    'preferences': {
      'destination': t.destination,
      'start_date': _date(t.startDate),
      'end_date': _date(t.endDate),
      'people_count': t.travelers,
      'travel_purpose': t.category,
    },
    'days': [
      for (final d in t.days)
        {
          'trip_date': _date(d.date),
          'weather_summary': d.weather.label,
          'items': [
            for (final s in d.stops)
              {
                'id': s.id,
                'time_slot': _time(s.time),
                'activity': s.name,
                'category': categoryToDb(s.category),
                'description': s.notes,
                'estimated_cost': s.cost,
              },
          ],
        },
    ],
  };
}

// ---- baris Supabase -> model --------------------------------------------

Itinerary itineraryFromRow(Map<String, dynamic> row) {
  // Relasi 1:1 bisa datang sebagai objek atau list berisi satu objek.
  final rawPrefs = row['itinerary_preferences'];
  final prefs = (rawPrefs is List
          ? (rawPrefs.isEmpty ? null : rawPrefs.first)
          : rawPrefs) as Map<String, dynamic>? ??
      const <String, dynamic>{};

  final rawDays = [...(row['itinerary_days'] as List? ?? const [])]
    ..sort((a, b) => _int(a['sort_order']).compareTo(_int(b['sort_order'])));

  final days = <ItineraryDay>[
    for (final d in rawDays.cast<Map<String, dynamic>>())
      () {
        final date = _parseDate(d['trip_date']);
        final items = [...(d['itinerary_day_items'] as List? ?? const [])]
          ..sort((a, b) =>
              _int(a['sort_order']).compareTo(_int(b['sort_order'])));
        return ItineraryDay(
          id: Itinerary.dayIdFor(date),
          date: date,
          weather: _parseWeather(d['weather_summary'], date),
          stops: [
            for (final i in items.cast<Map<String, dynamic>>())
              Stop(
                id: i['id'] as String,
                name: (i['activity'] ?? '').toString(),
                time: _parseTime(i['time_slot']),
                notes: (i['description'] ?? '').toString(),
                cost: _int(i['estimated_cost']),
                category: categoryFromDb(i['category'] as String?),
              ),
          ],
        );
      }(),
  ];

  final start = prefs['start_date'] != null
      ? _parseDate(prefs['start_date'])
      : (days.isNotEmpty ? days.first.date : DateTime.now());
  final end = prefs['end_date'] != null
      ? _parseDate(prefs['end_date'])
      : (days.isNotEmpty ? days.last.date : start);

  return Itinerary(
    id: row['id'] as String,
    destination:
        (prefs['destination'] ?? row['trip_name'] ?? 'Trip').toString(),
    startDate: start,
    endDate: end,
    travelers: _int(prefs['people_count']).clamp(1, 999),
    category: (prefs['travel_purpose'] as String?) ?? 'Liburan',
    budget: _int(row['budget']),
    // Lengkapi hari yang hilang (mis. hasil AI kurang satu hari).
    days: Itinerary.buildDays(start, end, existing: days),
  );
}
