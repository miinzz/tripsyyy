import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;

import '../data/profile_store.dart';
import '../main.dart' show supabase;
import '../theme.dart';
import 'app_container.dart';
import 'profile_avatar.dart';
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

        ProfileStore.instance.ensureLoaded();

        return ListenableBuilder(
          listenable: ProfileStore.instance,
          builder: (context, _) {
            final profile = ProfileStore.instance.profile;
            final metaName = (user.userMetadata?['full_name'] as String?)?.trim();
            final fallbackName = (metaName == null || metaName.isEmpty)
                ? (user.email ?? '').split('@').first
                : metaName;
            final name = (profile != null && profile.fullName.trim().isNotEmpty)
                ? profile.fullName
                : fallbackName;

            return _UserMenu(
              name: name,
              email: (profile != null && profile.email.isNotEmpty)
                  ? profile.email
                  : (user.email ?? ''),
              avatarUrl: profile?.avatarUrl ?? '',
              fg: fg,
            );
          },
        );
      },
    );
  }
}

enum _MenuAction { profile, itinerary, signOut }

class _UserMenu extends StatefulWidget {
  const _UserMenu({
    required this.name,
    required this.email,
    required this.avatarUrl,
    required this.fg,
  });

  final String name;
  final String email;
  final String avatarUrl;
  final Color fg;

  @override
  State<_UserMenu> createState() => _UserMenuState();
}

class _UserMenuState extends State<_UserMenu> {
  bool _hovered = false;
  bool _open = false;

  String get _initials {
    final parts = widget.name.trim().split(RegExp(r'\s+'));
    final letters = parts.take(2).map((p) => p.isEmpty ? '' : p[0]).join();
    return letters.isEmpty ? '?' : letters.toUpperCase();
  }

  Future<void> _onSelected(_MenuAction action) async {
    final nav = Navigator.of(context);
    switch (action) {
      case _MenuAction.profile:
        nav.pushNamed('/profile');
      case _MenuAction.itinerary:
        nav.pushNamed('/itinerary');
      case _MenuAction.signOut:
        await supabase.auth.signOut();
        nav.pushNamedAndRemoveUntil('/', (r) => false);
    }
  }

  PopupMenuItem<_MenuAction> _item(
    _MenuAction value,
    IconData icon,
    String label, {
    Color color = AppColors.foreground,
  }) {
    return PopupMenuItem(
      value: value,
      height: 44,
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: color, fontSize: 14)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.fg;
    final active = _hovered || _open;

    return PopupMenuButton<_MenuAction>(
      tooltip: '',
      offset: const Offset(0, 52),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: const Color(0x330F172A),
      constraints: const BoxConstraints(minWidth: 240),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      onOpened: () => setState(() => _open = true),
      onCanceled: () => setState(() => _open = false),
      onSelected: (a) {
        setState(() => _open = false);
        _onSelected(a);
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.foreground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.email,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
        ),
        const PopupMenuDivider(),
        _item(_MenuAction.profile, Icons.person_outline, 'Profil saya'),
        _item(_MenuAction.itinerary, Icons.map_outlined, 'Itinerary saya'),
        const PopupMenuDivider(),
        _item(
          _MenuAction.signOut,
          Icons.logout_rounded,
          'Keluar',
          color: AppColors.destructive,
        ),
      ],
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
          decoration: BoxDecoration(
            color: fg.withValues(alpha: active ? 0.14 : 0.08),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: fg.withValues(alpha: 0.16)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ProfileAvatar(
                avatarUrl: widget.avatarUrl,
                initials: _initials,
                size: 32,
                initialsStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(
                  widget.name,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              AnimatedRotation(
                turns: _open ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: fg.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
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
