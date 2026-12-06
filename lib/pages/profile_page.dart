import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/profile_repository.dart';
import '../main.dart' show supabase;
import '../models/user_profile.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import '../widgets/asset_photo.dart';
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
  final _picker = ImagePicker();
  UserProfile? _profile;
  bool _loading = true;
  bool _saving = false;
  bool _avatarLoading = false;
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

  Future<void> _pickAndUploadAvatar() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _avatarLoading = true);
    try {
      final bytes = await picked.readAsBytes();
      final updated = await profileRepository.uploadAvatar(
        bytes: bytes,
        fileName: picked.name,
        mimeType: picked.mimeType,
      );
      if (!mounted) return;
      setState(() {
        _profile = updated;
        _avatarLoading = false;
      });
      messenger.showSnackBar(
        const SnackBar(content: Text('Foto profil diperbarui')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _avatarLoading = false);
      final msg = e.toString().replaceFirst('Exception: ', '');
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal mengunggah foto: $msg')),
      );
    }
  }

  Future<void> _deleteAvatar() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _avatarLoading = true);
    try {
      final updated = await profileRepository.deleteAvatar();
      if (!mounted) return;
      setState(() {
        _profile = updated;
        _avatarLoading = false;
      });
      messenger.showSnackBar(
        const SnackBar(content: Text('Foto profil dihapus')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _avatarLoading = false);
      final msg = e.toString().replaceFirst('Exception: ', '');
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal menghapus foto: $msg')),
      );
    }
  }

  void _showAvatarOptions() {
    if (_avatarLoading || _profile == null) return;
    final hasAvatar = _profile!.avatarUrl.isNotEmpty;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Foto profil',
                    style: serif(size: 18, weight: FontWeight.w700),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(hasAvatar ? 'Ganti foto' : 'Pilih foto dari galeri'),
                subtitle: const Text('Maks. 2 MB (JPG, PNG, WEBP)'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickAndUploadAvatar();
                },
              ),
              if (hasAvatar)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline,
                    color: AppColors.destructive,
                  ),
                  title: const Text(
                    'Hapus foto',
                    style: TextStyle(color: AppColors.destructive),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _deleteAvatar();
                  },
                ),
            ],
          ),
        ),
      ),
    );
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
              FilledButton(
                onPressed: _load,
                style: FilledButton.styleFrom(shape: _buttonShape),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _ProfileHeader(
          profile: profile,
          saving: _saving,
          avatarLoading: _avatarLoading,
          onEdit: _edit,
          onChangeAvatar: _showAvatarOptions,
        ),
        const SizedBox(height: 20),
        const _TripStats(),
        const SizedBox(height: 28),
        const _SectionTitle('Informasi Akun'),
        _Section(
          children: [
            _InfoRow(
              icon: Icons.person_outline,
              label: 'Nama lengkap',
              value: profile.fullName,
            ),
            _InfoRow(
              icon: Icons.mail_outline,
              label: 'Email',
              value: profile.email,
            ),
            _InfoRow(
              icon: Icons.phone_outlined,
              label: 'Telepon',
              value: profile.phone,
            ),
            _InfoRow(
              icon: Icons.location_city_outlined,
              label: 'Kota',
              value: profile.city,
            ),
            if (profile.joinedAt != null)
              _InfoRow(
                icon: Icons.event_outlined,
                label: 'Bergabung sejak',
                value: dateShort(profile.joinedAt!),
              ),
          ],
        ),
        const SizedBox(height: 28),
        const _SectionTitle('Pengaturan'),
        _Section(
          children: [
            _ActionRow(
              icon: Icons.lock_outline,
              label: 'Ubah kata sandi',
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Fitur ini belum tersedia')),
              ),
            ),
            _ActionRow(
              icon: Icons.logout_rounded,
              label: 'Keluar',
              color: AppColors.destructive,
              onTap: _signOut,
            ),
          ],
        ),
      ],
    );
  }
}

const _bannerImage = 'https://i.ibb.co.com/DfBV597h/beranda-welcome-image.jpg';

const _softField = Color(0xFFF8FAFC);

final _buttonShape =
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

class _Banner extends StatelessWidget {
  const _Banner({required this.height, this.child});

  final double height;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const AssetPhoto(_bannerImage, semanticLabel: 'Pemandangan'),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x33000000), Color(0xB30B1220)],
                ),
              ),
            ),
            if (child != null) child!,
          ],
        ),
      ),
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
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Banner(
          height: 240,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'Masuk ke akun Anda',
                  textAlign: TextAlign.center,
                  style: serif(
                    size: 28,
                    weight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Simpan itinerary, atur profil, dan lanjutkan rencana '
                  'perjalanan Anda di mana saja.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.white80, height: 1.5),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 52,
          child: FilledButton(
            onPressed: () => _openAuth(context),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: _buttonShape,
              textStyle:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            child: const Text('Masuk'),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 52,
          child: OutlinedButton(
            onPressed: () => _openAuth(context, signUp: true),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.border),
              backgroundColor: _softField,
              shape: _buttonShape,
              textStyle:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            child: const Text('Daftar'),
          ),
        ),
      ],
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.profile,
    required this.saving,
    required this.avatarLoading,
    required this.onEdit,
    required this.onChangeAvatar,
  });

  final UserProfile profile;
  final bool saving;
  final bool avatarLoading;
  final VoidCallback onEdit;
  final VoidCallback onChangeAvatar;

  @override
  Widget build(BuildContext context) {
    const avatarSize = 104.0;

    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            const _Banner(height: 160),
            Positioned(
              bottom: -avatarSize / 2,
              child: GestureDetector(
                onTap: avatarLoading ? null : onChangeAvatar,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x1A0F172A),
                            blurRadius: 16,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: _Avatar(
                        profile: profile,
                        size: avatarSize - 8,
                        loading: avatarLoading,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Material(
                        color: AppColors.primary,
                        shape: const CircleBorder(
                          side: BorderSide(color: Colors.white, width: 2),
                        ),
                        elevation: 2,
                        child: InkWell(
                          onTap: avatarLoading ? null : onChangeAvatar,
                          customBorder: const CircleBorder(),
                          child: const SizedBox(
                            width: 32,
                            height: 32,
                            child: Icon(
                              Icons.camera_alt_outlined,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: avatarSize / 2 + 14),
        Text(
          profile.fullName,
          textAlign: TextAlign.center,
          style: serif(size: 26, weight: FontWeight.w700, height: 1.2),
        ),
        const SizedBox(height: 4),
        Text(
          profile.email,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.mutedForeground),
        ),
        if (profile.city.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_on_outlined,
                    size: 15, color: AppColors.primary),
                const SizedBox(width: 4),
                Text(
                  profile.city,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
        if (profile.bio.isNotEmpty) ...[
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Text(
              profile.bio,
              textAlign: TextAlign.center,
              style: const TextStyle(height: 1.5),
            ),
          ),
        ],
        const SizedBox(height: 18),
        SizedBox(
          height: 44,
          child: FilledButton.icon(
            onPressed: saving ? null : onEdit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primarySoft,
              foregroundColor: AppColors.primary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shape: _buttonShape,
              textStyle:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            icon: saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.edit_outlined, size: 18),
            label: Text(saving ? 'Menyimpan...' : 'Edit profil'),
          ),
        ),
      ],
    );
  }
}

class _Avatar extends StatefulWidget {
  const _Avatar({
    required this.profile,
    required this.size,
    this.loading = false,
  });

  final UserProfile profile;
  final double size;
  final bool loading;

  @override
  State<_Avatar> createState() => _AvatarState();
}

class _AvatarState extends State<_Avatar> {
  bool _imageFailed = false;

  @override
  void didUpdateWidget(covariant _Avatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.avatarUrl != widget.profile.avatarUrl) {
      _imageFailed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.profile.avatarUrl.trim();
    final showNetwork = url.isNotEmpty && !_imageFailed;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircleAvatar(
            radius: widget.size / 2,
            backgroundColor: AppColors.primary,
            backgroundImage: showNetwork ? NetworkImage(url) : null,
            onBackgroundImageError: showNetwork
                ? (_, __) {
                    if (mounted && !_imageFailed) {
                      setState(() => _imageFailed = true);
                    }
                  }
                : null,
            child: showNetwork
                ? null
                : Container(
                    width: widget.size,
                    height: widget.size,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF60A5FA), AppColors.primary],
                      ),
                    ),
                    child: Text(
                      widget.profile.initials,
                      style: serif(
                        size: widget.size * 0.36,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
          ),
          if (widget.loading)
            Container(
              decoration: const BoxDecoration(
                color: AppColors.black50,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TripStats extends StatelessWidget {
  const _TripStats();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 112,
      child: StoreGate(
        builder: (context, store) {
          final trips = store.items;
          final days = trips.fold<int>(0, (s, t) => s + t.durationDays);
          final stops = trips.fold<int>(0, (s, t) => s + t.stopCount);
          return Row(
            children: [
              _Stat(
                icon: Icons.flight_takeoff_rounded,
                value: '${trips.length}',
                label: 'Trip',
              ),
              const SizedBox(width: 12),
              _Stat(
                icon: Icons.calendar_today_outlined,
                value: '$days',
                label: 'Hari',
              ),
              const SizedBox(width: 12),
              _Stat(
                icon: Icons.place_outlined,
                value: '$stops',
                label: 'Stop',
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          color: _softField,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _IconTile(icon: icon, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: serif(size: 22, weight: FontWeight.w700, height: 1.1),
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
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({
    required this.icon,
    this.size = 40,
    this.color = AppColors.primary,
  });

  final IconData icon;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, size: size * 0.5, color: color),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.foreground,
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                indent: 68,
                color: AppColors.border,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _IconTile(icon: icon),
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
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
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
    final tint = color == AppColors.foreground ? AppColors.primary : color;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            _IconTile(icon: icon, color: tint),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.mutedForeground),
          ],
        ),
      ),
    );
  }
}
