import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/env.dart';
import '../models/explore_destination.dart';
import 'explore_destinations.dart';

abstract class ExploreRepository {
  Future<List<ExploreDestination>> fetchAll();
}

class LocalExploreRepository implements ExploreRepository {
  @override
  Future<List<ExploreDestination>> fetchAll() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return exploreDestinations;
  }
}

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

final ExploreRepository exploreRepository = SupabaseConfig.isConfigured
    ? SupabaseExploreRepository(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.anonKey,
      )
    : LocalExploreRepository();