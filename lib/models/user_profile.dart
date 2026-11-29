
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone = '',
    this.city = '',
    this.bio = '',
    this.avatarUrl = '',
    this.joinedAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String city;
  final String bio;
  final String avatarUrl;
  final DateTime? joinedAt;

  /// Inisial untuk avatar bila belum ada foto, mis. "Rina Wulandari" -> "RW".
  String get initials {
    final parts =
        fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? city,
    String? bio,
    String? avatarUrl,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email,
      phone: phone ?? this.phone,
      city: city ?? this.city,
      bio: bio ?? this.bio,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      joinedAt: joinedAt,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    String s(String key) => (json[key] ?? '').toString();
    return UserProfile(
      id: s('id'),
      fullName: s('full_name'),
      email: s('email'),
      phone: s('phone'),
      city: s('city'),
      bio: s('bio'),
      avatarUrl: s('avatar_url'),
      joinedAt: DateTime.tryParse(s('created_at')),
    );
  }

  /// Dipakai saat menyimpan perubahan (email & id tidak ikut diubah).
  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'city': city,
        'bio': bio,
        'avatar_url': avatarUrl,
      };
}