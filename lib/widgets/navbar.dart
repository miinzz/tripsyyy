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

  final String activeRoute;

  final bool dark;

  final bool glass;

  static const _duration = Duration(milliseconds: 250);

  @override
  Widget build(BuildContext context) {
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
            _Brand(color: fg, onDark: t < 0.5),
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
            if (isMd) _AuthActions(fg: fg),
          ],
        ),
      ),
    );
    if (g == 0) return bar;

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
                color: Colors.white.withValues(alpha: (0.08 + 0.10 * t) * g),
              ),
            ),
          ),
          child: bar,
        ),
      ),
    );
  }
}

class NavStyle {
  const NavStyle({required this.fg, required this.active});
  final Color fg;
  final Color active;
}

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

class _AuthButton extends StatelessWidget {
  const _AuthButton({
    required this.label,
    this.arguments,
    this.light = false,
  });

  final String label;
  final Object? arguments;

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
  const _Brand({required this.color, required this.onDark});

  final Color color;
  final bool onDark;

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
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: TripsyLogo(
                key: ValueKey(onDark),
                size: 32,
                onDark: onDark,
              ),
            ),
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

class NavLink extends StatefulWidget {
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
  State<NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<NavLink> {
  static const _duration = Duration(milliseconds: 200);

  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final blue = widget.style?.active ?? AppColors.primary;
    final fg = widget.style?.fg ?? AppColors.foreground;
    final color = _hovered ? blue : fg;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final nav = Navigator.of(context);
          if (widget.route == '/') {
            nav.pushNamedAndRemoveUntil('/', (r) => false);
          } else {
            nav.pushNamed(widget.route, arguments: widget.arguments);
          }
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedDefaultTextStyle(
              duration: _duration,
              curve: Curves.easeOut,
              style: TextStyle(
                fontSize: 16,
                height: 1.5,
                color: color,
                fontWeight: widget.active ? FontWeight.w600 : FontWeight.w400,
              ),
              child: Text(widget.label),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: -2,
              child: Center(
                child: AnimatedFractionallySizedBox(
                  duration: _duration,
                  curve: Curves.easeOut,
                  widthFactor: _hovered ? 1 : 0,
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      color: blue,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
