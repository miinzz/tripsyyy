import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart' show supabase;
import '../models/user_profile.dart';

abstract class ProfileRepository {
  Future<UserProfile> getProfile();

  Future<UserProfile> updateProfile(UserProfile profile);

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

  @override
  Future<void> signOut() => supabase.auth.signOut();
}

final ProfileRepository profileRepository = SupabaseProfileRepository();
