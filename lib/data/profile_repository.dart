import '../models/user_profile.dart';


abstract class ProfileRepository {
  /// Mengambil profil pengguna yang sedang login.
  Future<UserProfile> getProfile();

  /// Menyimpan perubahan dan mengembalikan data terbaru dari server.
  Future<UserProfile> updateProfile(UserProfile profile);

  /// Keluar dari akun (hapus token / sesi).
  Future<void> signOut();
}

/// Implementasi sementara: data contoh di memori (hilang saat dimuat ulang).
class InMemoryProfileRepository implements ProfileRepository {
  UserProfile _profile = UserProfile(
    id: 'demo-1',
    fullName: 'Rina Wulandari',
    email: 'rina@tripsy.co',
    phone: '0812-3456-7890',
    city: 'Surabaya',
    bio: 'Suka jalan-jalan dan mencatat rencana perjalanan.',
    joinedAt: DateTime(2026, 1, 15),
  );

  @override
  Future<UserProfile> getProfile() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return _profile;
  }

  @override
  Future<UserProfile> updateProfile(UserProfile profile) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    _profile = profile;
    return _profile;
  }

  @override
  Future<void> signOut() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
}

// ---------------------------------------------------------------------------
// CONTOH untuk REST API (butuh paket `http` di pubspec.yaml:  http: ^1.2.0).
// Hapus tanda // lalu sesuaikan baseUrl, endpoint, dan cara menyimpan token.
//
// import 'dart:convert';
// import 'package:http/http.dart' as http;
//
// class ApiProfileRepository implements ProfileRepository {
//   ApiProfileRepository({required this.baseUrl, required this.token});
//   final String baseUrl; // mis. https://api.tripsy.co
//   final String token;

final ProfileRepository profileRepository = InMemoryProfileRepository();