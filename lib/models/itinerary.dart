import 'package:flutter/material.dart';

import '../utils/formatters.dart';

enum StopCategory { transport, lodging, food, activity }

extension StopCategoryX on StopCategory {
  String get label {
    switch (this) {
      case StopCategory.transport:
        return 'Transport';
      case StopCategory.lodging:
        return 'Penginapan';
      case StopCategory.food:
        return 'Makan';
      case StopCategory.activity:
        return 'Aktivitas';
    }
  }

  IconData get icon {
    switch (this) {
      case StopCategory.transport:
        return Icons.directions_car_outlined;
      case StopCategory.lodging:
        return Icons.hotel_outlined;
      case StopCategory.food:
        return Icons.restaurant_outlined;
      case StopCategory.activity:
        return Icons.local_activity_outlined;
    }
  }

  /// Warna kategori dari palet biru Tripsy (bar anggaran, latar lembut).
  Color get color {
    switch (this) {
      case StopCategory.transport:
        return const Color(0xFF1B365D); // navy
      case StopCategory.lodging:
        return const Color(0xFF005A9C); // primary
      case StopCategory.food:
        return const Color(0xFF60C1E5); // sky
      case StopCategory.activity:
        return const Color(0xFFA0E0EF); // sky light
    }
  }

  /// Varian terang untuk kartu berlatar navy (kartu biaya).
  Color get onDark {
    switch (this) {
      case StopCategory.transport:
        return const Color(0xFFA0E0EF); // sky light
      case StopCategory.lodging:
        return const Color(0xFF60C1E5); // sky
      case StopCategory.food:
        return const Color(0xFF4A9BE0); // primary terang
      case StopCategory.activity:
        return const Color(0xFFE3F5FB); // biru sangat muda
    }
  }

  /// Versi gelap dari [color] untuk teks & ikon agar tetap terbaca
  /// di atas latar putih (sky & sky light terlalu terang untuk teks).
  Color get ink {
    switch (this) {
      case StopCategory.transport:
        return const Color(0xFF1B365D);
      case StopCategory.lodging:
        return const Color(0xFF005A9C);
      case StopCategory.food:
        return const Color(0xFF1A7BA6);
      case StopCategory.activity:
        return const Color(0xFF237A8C);
    }
  }
}

const tripCategories = ['Liburan', 'Keluarga', 'Petualangan', 'Bisnis'];

class Weather {
  const Weather(this.temp, this.condition);

  final int temp;
  final String condition;

  IconData get icon {
    if (condition.startsWith('Hujan')) return Icons.grain;
    if (condition.startsWith('Cerah berawan')) return Icons.wb_cloudy_outlined;
    if (condition.startsWith('Cerah')) return Icons.wb_sunny_outlined;
    if (condition.startsWith('Berawan')) return Icons.cloud_outlined;
    return Icons.cloud_queue;
  }

  String get label => '$temp° $condition';

  static const _conditions = [
    'Cerah',
    'Berawan',
    'Cerah berawan',
    'Hujan ringan',
  ];

  static Weather estimate(DateTime date) {
    final seed = date.day + date.month * 3;
    return Weather(24 + seed % 8, _conditions[seed % _conditions.length]);
  }
}

class Stop {
  Stop({
    required this.id,
    required this.name,
    this.time,
    this.notes = '',
    this.cost = 0,
    this.category = StopCategory.activity,
  });

  final String id;
  String name;
  TimeOfDay? time;
  String notes;
  int cost;
  StopCategory category;
}

class ItineraryDay {
  ItineraryDay({
    required this.id,
    required this.date,
    required this.weather,
    List<Stop>? stops,
  }) : stops = stops ?? <Stop>[];

  final String id;
  final DateTime date;
  Weather weather;
  final List<Stop> stops;

  int get totalCost => stops.fold(0, (sum, s) => sum + s.cost);

  Map<StopCategory, int> get costByCategory {
    final result = <StopCategory, int>{
      for (final c in StopCategory.values) c: 0,
    };
    for (final s in stops) {
      result[s.category] = (result[s.category] ?? 0) + s.cost;
    }
    return result;
  }
}

class Itinerary {
  Itinerary({
    required this.id,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.travelers,
    required this.days,
    this.category = 'Liburan',
    this.budget = 0,
  });

  final String id;
  String destination;
  DateTime startDate;
  DateTime endDate;
  int travelers;
  String category;
  int budget;
  List<ItineraryDay> days;

  int get durationDays => daysBetweenInclusive(startDate, endDate);

  int get totalCost => days.fold(0, (sum, d) => sum + d.totalCost);

  int get stopCount => days.fold(0, (sum, d) => sum + d.stops.length);

  Map<StopCategory, int> get costByCategory {
    final result = <StopCategory, int>{
      for (final c in StopCategory.values) c: 0,
    };
    for (final d in days) {
      for (final s in d.stops) {
        result[s.category] = (result[s.category] ?? 0) + s.cost;
      }
    }
    return result;
  }

  ItineraryDay? dayById(String dayId) {
    for (final d in days) {
      if (d.id == dayId) return d;
    }
    return null;
  }

  static String dayIdFor(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'd${d.year}${two(d.month)}${two(d.day)}';
  }

  static List<ItineraryDay> buildDays(
    DateTime start,
    DateTime end, {
    List<ItineraryDay> existing = const [],
  }) {
    final byId = {for (final d in existing) d.id: d};
    final count = daysBetweenInclusive(start, end);
    final result = <ItineraryDay>[];
    for (var i = 0; i < count; i++) {
      final date = DateTime(start.year, start.month, start.day + i);
      final id = dayIdFor(date);
      result.add(
        byId[id] ??
            ItineraryDay(id: id, date: date, weather: Weather.estimate(date)),
      );
    }
    return result;
  }
}
