import 'package:flutter/material.dart';

import '../data/profile_repository.dart';
import '../main.dart' show supabase;
import '../models/user_profile.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import '../widgets/bottom_menu_bar.dart';
import '../widgets/itinerary_common.dart';
import '../widgets/navbar.dart';
import '../widgets/profile_edit_sheet.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  UserProfile? _profile;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  bool get _isGuest => supabase.auth.currentUser == null;

  @override
  void initState() {
    super.initState();
    if (_isGuest) {
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await profileRepository.getProfile();
      if (!mounted) return;
      setState(() {
        _profile = p;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _edit() async {
    final current = _profile;
    if (current == null) return;
    final edited = await showProfileEditor(context, current);
    if (edited == null || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final saved = await profileRepository.updateProfile(edited);
      if (!mounted) return;
      setState(() {
        _profile = saved;
        _saving = false;
      });
      messenger.showSnackBar(const SnackBar(content: Text('Profil disimpan')));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    }
  }

  Future<void> _signOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.destructive),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await profileRepository.signOut();
      navigator.pushNamedAndRemoveUntil('/', (r) => false);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal keluar: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: const BottomMenuBar(current: '/profile'),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: const SafeArea(
              bottom: false,
              child: SiteNavbar(activeRoute: '/profile'),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: _buildBody(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isGuest) return const _GuestView();
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final profile = _profile;
    if (_error != null || profile == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined,
                  size: 48, color: AppColors.mutedForeground),
              const SizedBox(height: 12),
              const Text('Profil gagal dimuat',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                _error ?? 'Terjadi kesalahan.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.mutedForeground),
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: _load, child: const Text('Coba lagi')),
            ],
          ),
        ),
      );
    }

    final isMd = Responsive.isMd(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
      children: [
        Text(
          'Profil',
          style: serif(
            size: isMd ? 36 : 28,
            weight: FontWeight.w800,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 20),
        _HeaderCard(profile: profile, saving: _saving, onEdit: _edit),
        const SizedBox(height: 16),
        const _TripStats(),
        const SizedBox(height: 24),
        const _SectionTitle('Informasi Akun'),
        Container(
          decoration: cardDecoration,
          child: Column(
            children: [
              _InfoRow(
                icon: Icons.person_outline,
                label: 'Nama lengkap',
                value: profile.fullName,
              ),
              const _Divider(),
              _InfoRow(
                icon: Icons.mail_outline,
                label: 'Email',
                value: profile.email,
              ),
              const _Divider(),
              _InfoRow(
                icon: Icons.phone_outlined,
                label: 'Telepon',
                value: profile.phone,
              ),
              const _Divider(),
              _InfoRow(
                icon: Icons.location_city_outlined,
                label: 'Kota',
                value: profile.city,
              ),
              if (profile.joinedAt != null) ...[
                const _Divider(),
                _InfoRow(
                  icon: Icons.event_outlined,
                  label: 'Bergabung sejak',
                  value: dateShort(profile.joinedAt!),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        const _SectionTitle('Pengaturan'),
        Container(
          decoration: cardDecoration,
          child: Column(
            children: [
              _ActionRow(
                icon: Icons.lock_outline,
                label: 'Ubah kata sandi',
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Fitur ini belum tersedia')),
                ),
              ),
              const _Divider(),
              _ActionRow(
                icon: Icons.logout,
                label: 'Keluar',
                color: AppColors.destructive,
                onTap: _signOut,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GuestView extends StatelessWidget {
  const _GuestView();

  void _openAuth(BuildContext context, {bool signUp = false}) {
    Navigator.of(context).pushNamed('/auth', arguments: {
      'redirect': '/profile',
      if (signUp) 'mode': 'signup',
    });
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  color: AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.person_outline,
                    size: 40, color: AppColors.primary),
              ),
              const SizedBox(height: 20),
              Text(
                'Masuk ke akun Anda',
                textAlign: TextAlign.center,
                style: serif(size: 26, weight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                'Simpan itinerary, atur profil, dan lanjutkan rencana '
                'perjalanan Anda di mana saja.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.mutedForeground, height: 1.5),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () => _openAuth(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Masuk'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: () => _openAuth(context, signUp: true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Daftar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.profile,
    required this.saving,
    required this.onEdit,
  });

  final UserProfile profile;
  final bool saving;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration,
      child: Column(
        children: [
          _Avatar(profile: profile),
          const SizedBox(height: 12),
          Text(
            profile.fullName,
            textAlign: TextAlign.center,
            style: serif(size: 24, weight: FontWeight.w800, height: 1.3),
          ),
          const SizedBox(height: 2),
          Text(
            profile.email,
            style: const TextStyle(color: AppColors.mutedForeground),
          ),
          if (profile.city.isNotEmpty) ...[
            const SizedBox(height: 8),
            MetaItem(icon: Icons.location_on_outlined, text: profile.city),
          ],
          if (profile.bio.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              profile.bio,
              textAlign: TextAlign.center,
              style: const TextStyle(height: 1.5),
            ),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: saving ? null : onEdit,
            icon: saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.edit_outlined, size: 18),
            label: Text(saving ? 'Menyimpan...' : 'Edit profil'),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final initials = Container(
      width: 88,
      height: 88,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primarySoft,
        shape: BoxShape.circle,
      ),
      child: Text(
        profile.initials,
        style: serif(
          size: 32,
          weight: FontWeight.w800,
          color: AppColors.primary,
        ),
      ),
    );

    if (profile.avatarUrl.isEmpty) return initials;
    return ClipOval(
      child: Image.network(
        profile.avatarUrl,
        width: 88,
        height: 88,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => initials,
      ),
    );
  }
}

class _TripStats extends StatelessWidget {
  const _TripStats();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: cardDecoration,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: SizedBox(
        height: 56,
        child: StoreGate(
          builder: (context, store) {
            final trips = store.items;
            final days = trips.fold<int>(0, (s, t) => s + t.durationDays);
            final stops = trips.fold<int>(0, (s, t) => s + t.stopCount);
            return Row(
              children: [
                _Stat(value: '${trips.length}', label: 'Trip'),
                const _VerticalLine(),
                _Stat(value: '$days', label: 'Hari'),
                const _VerticalLine(),
                _Stat(value: '$stops', label: 'Stop'),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: serif(size: 24, weight: FontWeight.w800, height: 1.2),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalLine extends StatelessWidget {
  const _VerticalLine();

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 36, color: AppColors.border);
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
          color: AppColors.mutedForeground,
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, color: AppColors.border);
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.mutedForeground),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.mutedForeground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value.isEmpty ? '-' : value,
                  style: const TextStyle(fontSize: 15, height: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.foreground,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: TextStyle(fontSize: 15, color: color)),
            ),
            const Icon(Icons.chevron_right, color: AppColors.mutedForeground),
          ],
        ),
      ),
    );
  }
}