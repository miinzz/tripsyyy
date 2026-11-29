import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/env.dart';
import '../models/explore_destination.dart';
import 'explore_destinations.dart';

/// Sumber data destinasi. Halaman Jelajahi tidak tahu data dari mana.
abstract class ExploreRepository {
  Future<List<ExploreDestination>> fetchAll();
}

/// Data cadangan dari kode (`explore_destinations.dart`). Dipakai bila
/// Supabase belum dikonfigurasi.
class LocalExploreRepository implements ExploreRepository {
  @override
  Future<List<ExploreDestination>> fetchAll() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return exploreDestinations;
  }
}

/// Mengambil tabel `destinations` lewat REST API Supabase (PostgREST).
/// Hanya baris `is_published = true`, urut `sort_order` lalu `created_at`.
class SupabaseExploreRepository implements ExploreRepository {
  SupabaseExploreRepository({
    required String url,
    required this.anonKey,
    http.Client? client,
  })  : baseUrl = url.replaceAll(RegExp(r'/+$'), ''),
        _client = client ?? http.Client();

  final String baseUrl;
  final String anonKey;
  final http.Client _client;

  @override
  Future<List<ExploreDestination>> fetchAll() async {
    final uri = Uri.parse('$baseUrl/rest/v1/destinations').replace(
      queryParameters: {
        'select': '*',
        'is_published': 'eq.true',
        'order': 'sort_order.asc,created_at.asc',
      },
    );

    final res = await _client.get(
      uri,
      headers: {'apikey': anonKey, 'Authorization': 'Bearer $anonKey'},
    ).timeout(const Duration(seconds: 15));

    if (res.statusCode != 200) {
      throw Exception('Gagal memuat destinasi (HTTP ${res.statusCode})');
    }

    final data = jsonDecode(utf8.decode(res.bodyBytes));
    if (data is! List) throw Exception('Format data tidak sesuai');

    return [
      for (final row in data)
        if (row is Map<String, dynamic>) ExploreDestination.fromJson(row),
    ];
  }
}

/// Repository yang dipakai aplikasi: Supabase bila sudah dikonfigurasi,
/// selain itu data lokal.
final ExploreRepository exploreRepository = SupabaseConfig.isConfigured
    ? SupabaseExploreRepository(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.anonKey,
      )
    : LocalExploreRepository();