import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart' show supabase;
import '../models/user_profile.dart';

abstract class ProfileRepository {
  Future<UserProfile> getProfile();

  Future<UserProfile> updateProfile(UserProfile profile);

  Future<UserProfile> uploadAvatar({
    required Uint8List bytes,
    required String fileName,
    String? mimeType,
  });

  Future<UserProfile> deleteAvatar();

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<void> signOut();
}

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

    final res = await supabase.auth.updateUser(UserAttributes(data: {
      'full_name': profile.fullName.trim(),
      'phone': profile.phone.trim(),
      'city': profile.city.trim(),
    }));

    return _build(res.user ?? user, row);
  }

  static const int _maxAvatarBytes = 2 * 1024 * 1024;
  static const String _avatarBucket = 'avatars';

  String _resolveContentType(String fileName, String? mimeType) {
    final mime = (mimeType ?? '').trim().toLowerCase();
    if (mime == 'image/jpeg' || mime == 'image/jpg') return 'image/jpeg';
    if (mime == 'image/png') return 'image/png';
    if (mime == 'image/webp') return 'image/webp';

    final lower = fileName.trim().toLowerCase();
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';

    throw Exception('Format foto harus JPG, PNG, atau WEBP');
  }

  Future<UserProfile> _saveAvatarUrl(User user, String? avatarUrl) async {
    const cols = 'display_name, bio, avatar_url, created_at';
    final values = {'avatar_url': avatarUrl};
    final row = await supabase
            .from('profiles')
            .update(values)
            .eq('id', user.id)
            .select(cols)
            .maybeSingle() ??
        await supabase
            .from('profiles')
            .insert({
              'id': user.id,
              'display_name': _build(user, null).fullName,
              ...values,
            })
            .select(cols)
            .single();
    return _build(user, row);
  }

  @override
  Future<UserProfile> uploadAvatar({
    required Uint8List bytes,
    required String fileName,
    String? mimeType,
  }) async {
    final user = _requireUser();
    if (bytes.isEmpty) {
      throw Exception('File foto kosong');
    }
    if (bytes.length > _maxAvatarBytes) {
      throw Exception('Ukuran foto maksimal 2 MB');
    }

    final contentType = _resolveContentType(fileName, mimeType);
    final path = '${user.id}/avatar.jpg';

    await supabase.storage.from(_avatarBucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );

    final baseUrl = supabase.storage.from(_avatarBucket).getPublicUrl(path);
    final versionedUrl = '$baseUrl?v=${DateTime.now().millisecondsSinceEpoch}';
    return _saveAvatarUrl(user, versionedUrl);
  }

  @override
  Future<UserProfile> deleteAvatar() async {
    final user = _requireUser();
    final path = '${user.id}/avatar.jpg';

    await supabase.storage.from(_avatarBucket).remove([path]);
    return _saveAvatarUrl(user, null);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _requireUser();
    final email = (user.email ?? '').trim();

    try {
      if (email.isNotEmpty) {
        await supabase.auth.signInWithPassword(
          email: email,
          password: currentPassword,
        );
      }
      await supabase.auth.updateUser(
        UserAttributes(
          password: newPassword,
          currentPassword: currentPassword,
        ),
      );
    } on AuthException catch (e) {
      throw AuthException(_friendlyPasswordError(e), statusCode: e.statusCode);
    }
  }

  String _friendlyPasswordError(AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('invalid login credentials') ||
        msg.contains('invalid password') ||
        msg.contains('incorrect')) {
      return 'Kata sandi saat ini salah.';
    }
    if (msg.contains('different from the old password') ||
        msg.contains('same_password')) {
      return 'Kata sandi baru harus berbeda dari kata sandi saat ini.';
    }
    if (msg.contains('at least') || msg.contains('weak')) {
      return 'Kata sandi terlalu lemah (minimal 6 karakter dan hindari sandi umum).';
    }
    if (msg.contains('reauthentication')) {
      return 'Sesi perlu verifikasi ulang. Silakan keluar lalu masuk kembali.';
    }
    if (e.statusCode == '429' || msg.contains('rate limit')) {
      return 'Terlalu banyak percobaan. Coba lagi beberapa menit lagi.';
    }
    return e.message;
  }

  @override
  Future<void> signOut() => supabase.auth.signOut();
}

final ProfileRepository profileRepository = SupabaseProfileRepository();
