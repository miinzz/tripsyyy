import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart' show supabase;
import '../models/user_profile.dart';

abstract class ProfileRepository {
  /// Mengambil profil pengguna yang sedang login.
  Future<UserProfile> getProfile();

  /// Menyimpan perubahan dan mengembalikan data terbaru dari server.
  Future<UserProfile> updateProfile(UserProfile profile);

  /// Keluar dari akun (hapus token / sesi).
  Future<void> signOut();
}

/// Profil user yang sedang login, dari Supabase.
///
/// Data dibagi dua karena tabel `profiles` bisa DIBACA PUBLIK (dipakai
/// fitur sosial seperti Snapsy & ulasan):
///   * publik  -> tabel `profiles`: display_name, bio, avatar_url
///   * privat  -> metadata akun Supabase Auth: phone, city (hanya pemilik
///                akun yang bisa membaca)
///   * email & tanggal bergabung -> dari akun Supabase Auth
class SupabaseProfileRepository implements ProfileRepository {
  User _requireUser() {
    final user = supabase.auth.currentUser;
    if (user == null) throw const AuthException('Belum login');
    return user;
  }

  UserProfile _build(User user, Map<String, dynamic>? row) {
    final meta = user.userMetadata ?? const <String, dynamic>{};
    String s(Object? v) => (v ?? '').toString();
    final displayName = s(row?['display_name']).trim();
    return UserProfile(
      id: user.id,
      fullName: displayName.isNotEmpty
          ? displayName
          : (s(meta['full_name']).trim().isNotEmpty
              ? s(meta['full_name']).trim()
              : (user.email ?? '').split('@').first),
      email: user.email ?? '',
      phone: s(meta['phone']),
      city: s(meta['city']),
      bio: s(row?['bio']),
      avatarUrl: s(row?['avatar_url']),
      joinedAt: DateTime.tryParse(s(row?['created_at']))?.toLocal() ??
          DateTime.tryParse(user.createdAt)?.toLocal(),
    );
  }

  @override
  Future<UserProfile> getProfile() async {
    final user = _requireUser();
    final row = await supabase
        .from('profiles')
        .select('display_name, bio, avatar_url, created_at')
        .eq('id', user.id)
        .maybeSingle();
    return _build(user, row);
  }

  @override
  Future<UserProfile> updateProfile(UserProfile profile) async {
    final user = _requireUser();

    // 1. Data publik -> tabel profiles. Hak UPDATE diberikan per kolom (id
    //    tidak termasuk), jadi pakai update biasa; insert hanya bila baris
    //    profil belum ada (mis. akun dibuat sebelum trigger dipasang).
    const cols = 'display_name, bio, avatar_url, created_at';
    final values = {
      'display_name': profile.fullName.trim(),
      'bio': profile.bio.trim(),
      'avatar_url': profile.avatarUrl.trim(),
    };
    final row = await supabase
            .from('profiles')
            .update(values)
            .eq('id', user.id)
            .select(cols)
            .maybeSingle() ??
        await supabase
            .from('profiles')
            .insert({'id': user.id, ...values})
            .select(cols)
            .single();

    // 2. Data privat -> metadata akun. full_name ikut diperbarui agar nama
    //    di navbar langsung berubah.
    final res = await supabase.auth.updateUser(UserAttributes(data: {
      'full_name': profile.fullName.trim(),
      'phone': profile.phone.trim(),
      'city': profile.city.trim(),
    }));

    return _build(res.user ?? user, row);
  }

  @override
  Future<void> signOut() => supabase.auth.signOut();
}

final ProfileRepository profileRepository = SupabaseProfileRepository();
