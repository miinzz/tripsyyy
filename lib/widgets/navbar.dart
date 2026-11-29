import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;

import '../main.dart' show supabase;
import '../theme.dart';
import 'app_container.dart';
import 'tripsy_logo.dart';

class SiteNavbar extends StatelessWidget {
  const SiteNavbar({
    super.key,
    this.activeRoute = '/',
    this.dark = false,
    this.glass = true,
  });

  /// Rute yang ditandai aktif pada menu ('/', '/explore', '/itinerary', '/profile').
  final String activeRoute;

  /// true: navbar berada di atas latar gelap -> teks putih, kaca gelap.
  /// false: latar terang -> teks gelap, kaca putih.
  final bool dark;

  /// true: tampilkan efek glassmorphism (blur + lapisan tipis).
  /// false: navbar tanpa latar sama sekali (menyatu dengan latar di belakangnya).
  final bool glass;

  static const _duration = Duration(milliseconds: 250);

  @override
  Widget build(BuildContext context) {
    // t = 0 -> mode gelap (teks putih), t = 1 -> mode terang (teks gelap).
    // g = 0 -> tanpa latar, g = 1 -> efek kaca penuh.
    return TweenAnimationBuilder<double>(
      tween: Tween(end: dark ? 0 : 1),
      duration: _duration,
      curve: Curves.easeOut,
      builder: (context, t, _) => TweenAnimationBuilder<double>(
        tween: Tween(end: glass ? 1 : 0),
        duration: _duration,
        curve: Curves.easeOut,
        builder: (context, g, _) => _build(context, t, g),
      ),
    );
  }

  Widget _build(BuildContext context, double t, double g) {
    final isMd = Responsive.isMd(context);
    final fg = Color.lerp(Colors.white, AppColors.foreground, t)!;
    final activeColor =
        Color.lerp(const Color(0xFF60A5FA), AppColors.primary, t)!;
    final style = NavStyle(fg: fg, active: activeColor);

    final bar = AppContainer(
      child: SizedBox(
        height: 64,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _Brand(color: fg),
            if (isMd)
              Row(
                children: [
                  NavLink(
                    label: 'Beranda',
                    route: '/',
                    active: activeRoute == '/',
                    style: style,
                  ),
                  const SizedBox(width: 20),
                  NavLink(
                    label: 'Jelajahi',
                    route: '/explore',
                    active: activeRoute == '/explore',
                    style: style,
                  ),
                  const SizedBox(width: 20),
                  NavLink(
                    label: 'Itinerary',
                    route: '/itinerary',
                    active: activeRoute == '/itinerary',
                    style: style,
                  ),
                  const SizedBox(width: 20),
                  NavLink(
                    label: 'Profil',
                    route: '/profile',
                    active: activeRoute == '/profile',
                    style: style,
                  ),
                ],
              ),
            // Selalu tampil (juga di HP) agar pengguna bisa masuk/daftar.
            _AuthActions(fg: fg),
          ],
        ),
      ),
    );

    // Tanpa latar: tanpa blur agar benar-benar menyatu.
    if (g == 0) return bar;

    // Glassmorphism: warna kaca mengikuti latar (gelap/terang) + blur.
    Color tint(double darkAlpha, double lightAlpha) => Color.lerp(
          AppColors.foreground.withValues(alpha: darkAlpha),
          Colors.white.withValues(alpha: lightAlpha),
          t,
        )!
            .withValues(
              alpha: (darkAlpha + (lightAlpha - darkAlpha) * t) * g,
            );

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24 * g, sigmaY: 24 * g),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [tint(0.45, 0.55), tint(0.30, 0.40)],
            ),
            border: Border(
              bottom: BorderSide(
                color: Colors.white
                    .withValues(alpha: (0.08 + 0.10 * t) * g),
              ),
            ),
          ),
          child: bar,
        ),
      ),
    );
  }
}

/// Warna teks navbar yang sedang berlaku (berubah saat halaman di-scroll).
class NavStyle {
  const NavStyle({required this.fg, required this.active});
  final Color fg;
  final Color active;
}

/// Kanan navbar: "Masuk / Daftar" saat belum login, nama + "Keluar" saat
/// sudah login. Ikut berubah otomatis mengikuti status Supabase Auth.
class _AuthActions extends StatelessWidget {
  const _AuthActions({required this.fg});

  final Color fg;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, _) {
        final user = supabase.auth.currentUser;
        if (user == null) {
          return const Row(
            children: [
              _AuthButton(label: 'Masuk', light: true),
              SizedBox(width: 8),
              _AuthButton(label: 'Daftar', arguments: {'mode': 'signup'}),
            ],
          );
        }

        final name = (user.userMetadata?['full_name'] as String?)?.trim();
        return Row(
          children: [
            // Nama disembunyikan di layar sempit agar navbar tidak sesak.
            if (Responsive.isMd(context)) ...[
              Text(
                (name == null || name.isEmpty) ? (user.email ?? '') : name,
                style: TextStyle(color: fg.withValues(alpha: 0.7)),
              ),
              const SizedBox(width: 12),
            ],
            TextButton(
              onPressed: () async {
                final nav = Navigator.of(context);
                await supabase.auth.signOut();
                nav.pushNamedAndRemoveUntil('/', (r) => false);
              },
              style: TextButton.styleFrom(foregroundColor: fg),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );
  }
}

/// Tombol biru terisi untuk "Masuk" / "Daftar".
class _AuthButton extends StatelessWidget {
  const _AuthButton({
    required this.label,
    this.arguments,
    this.light = false,
  });

  final String label;
  final Object? arguments;

  /// true: latar putih + teks biru; false: latar biru + teks putih.
  final bool light;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: () =>
          Navigator.of(context).pushNamed('/auth', arguments: arguments),
      style: FilledButton.styleFrom(
        backgroundColor: light ? Colors.white : AppColors.primary,
        foregroundColor: light ? AppColors.primary : Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        minimumSize: const Size(0, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context)
            .pushNamedAndRemoveUntil('/', (route) => false),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const TripsyLogo(size: 32),
            const SizedBox(width: 8),
            Text(
              'Tripsy',
              style: TextStyle(
                fontSize: 20,
                height: 1.4,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Link navigasi teks sederhana.
class NavLink extends StatelessWidget {
  const NavLink({
    super.key,
    required this.label,
    required this.route,
    this.active = false,
    this.arguments,
    this.style,
  });

  final String label;
  final String route;
  final bool active;
  final Object? arguments;
  final NavStyle? style;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final nav = Navigator.of(context);
          if (route == '/') {
            nav.pushNamedAndRemoveUntil('/', (r) => false);
          } else {
            nav.pushNamed(route, arguments: arguments);
          }
        },
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16,
            height: 1.5,
            color: active
                ? (style?.active ?? AppColors.primary)
                : (style?.fg ?? AppColors.foreground),
          ),
        ),
      ),
    );
  }
}
