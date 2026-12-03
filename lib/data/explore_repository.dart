import '../main.dart' show supabase;
import '../models/explore_destination.dart';
import 'explore_destinations.dart';

/// Sumber data destinasi. Halaman Jelajahi tidak tahu data dari mana.
abstract class ExploreRepository {
  Future<List<ExploreDestination>> fetchAll();
}

/// Data cadangan dari kode (`explore_destinations.dart`), mis. untuk uji UI
/// tanpa database.
class LocalExploreRepository implements ExploreRepository {
  @override
  Future<List<ExploreDestination>> fetchAll() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return exploreDestinations;
  }
}

/// Tabel `destinations` lewat klien Supabase yang sudah di-init di
/// `main.dart` (ikut membawa sesi login bila ada).
/// Hanya baris `is_published = true`, urut `sort_order` lalu `created_at`.
class SupabaseExploreRepository implements ExploreRepository {
  @override
  Future<List<ExploreDestination>> fetchAll() async {
    final rows = await supabase
        .from('destinations')
        .select()
        .eq('is_published', true)
        .order('sort_order', ascending: true)
        .order('created_at', ascending: true)
        .timeout(const Duration(seconds: 15));

    return [for (final row in rows) ExploreDestination.fromJson(row)];
  }
}

/// Repository yang dipakai aplikasi.
final ExploreRepository exploreRepository = SupabaseExploreRepository();
