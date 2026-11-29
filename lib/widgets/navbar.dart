import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;

import '../main.dart' show supabase;
import '../theme.dart';
import 'app_container.dart';
import 'tripsy_logo.dart';

class SiteNavbar extends StatelessWidget {
  const SiteNavbar({super.key, this.activeRoute = '/'});

  /// Rute yang ditandai aktif pada menu ('/', '/explore', '/itinerary', '/profile').
  final String activeRoute;

  @override
  Widget build(BuildContext context) {
    final isMd = Responsive.isMd(context);

    return AppContainer(
      child: SizedBox(
        height: 64,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const _Brand(),
            if (isMd)
              Row(
                children: [
                  NavLink(
                    label: 'Beranda',
                    route: '/',
                    active: activeRoute == '/',
                  ),
                  const SizedBox(width: 20),
                  NavLink(
                    label: 'Jelajahi',
                    route: '/explore',
                    active: activeRoute == '/explore',
                  ),
                  const SizedBox(width: 20),
                  NavLink(
                    label: 'Itinerary',
                    route: '/itinerary',
                    active: activeRoute == '/itinerary',
                  ),
                  const SizedBox(width: 20),
                  NavLink(
                    label: 'Profil',
                    route: '/profile',
                    active: activeRoute == '/profile',
                  ),
                ],
              ),
            // Selalu tampil (juga di HP) agar pengguna bisa masuk/daftar.
            const _AuthActions(),
          ],
        ),
      ),
    );
  }
}

/// Kanan navbar: "Masuk / Daftar" saat belum login, nama + "Keluar" saat
/// sudah login. Ikut berubah otomatis mengikuti status Supabase Auth.
class _AuthActions extends StatelessWidget {
  const _AuthActions();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, _) {
        final user = supabase.auth.currentUser;
        if (user == null) {
          return const Row(
            children: [
              NavLink(label: 'Masuk', route: '/auth'),
              SizedBox(width: 8),
              NavLink(
                label: 'Daftar',
                route: '/auth',
                arguments: {'mode': 'signup'},
              ),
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
                style: const TextStyle(color: AppColors.mutedForeground),
              ),
              const SizedBox(width: 12),
            ],
            TextButton(
              onPressed: () async {
                final nav = Navigator.of(context);
                await supabase.auth.signOut();
                nav.pushNamedAndRemoveUntil('/', (r) => false);
              },
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context)
            .pushNamedAndRemoveUntil('/', (route) => false),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TripsyLogo(size: 32),
            SizedBox(width: 8),
            Text(
              'Tripsy',
              style: TextStyle(
                fontSize: 20,
                height: 1.4,
                fontWeight: FontWeight.w700,
                color: AppColors.foreground,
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
  });

  final String label;
  final String route;
  final bool active;
  final Object? arguments;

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
            color: active ? AppColors.primary : AppColors.foreground,
          ),
        ),
      ),
    );
  }
}
