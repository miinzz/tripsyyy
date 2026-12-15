import 'package:flutter/material.dart';

import '../theme.dart';

class BottomMenuBar extends StatelessWidget {
  const BottomMenuBar({super.key, required this.current});

  final String current;

  static const _items = <_MenuItem>[
    _MenuItem('Beranda', '/', Icons.home_outlined, Icons.home),
    _MenuItem('Jelajahi', '/explore', Icons.explore_outlined, Icons.explore),
    _MenuItem('Itinerary', '/itinerary', Icons.map_outlined, Icons.map),
    _MenuItem('Profil', '/profile', Icons.person_outline, Icons.person),
  ];

  void _go(BuildContext context, String route) {
    if (route == current) return;
    final nav = Navigator.of(context);
    if (route == '/') {
      nav.pushNamedAndRemoveUntil('/', (r) => false);
    } else {
      nav.pushNamedAndRemoveUntil(route, (r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (Responsive.isMd(context)) return const SizedBox.shrink();

    var selected = _items.indexWhere((i) => i.route == current);
    if (selected < 0) selected = 0;

    return NavigationBar(
      selectedIndex: selected,
      backgroundColor: AppColors.background,
      indicatorColor: AppColors.skyLight.withValues(alpha: 0.6),
      onDestinationSelected: (index) => _go(context, _items[index].route),
      destinations: [
        for (final i in _items)
          NavigationDestination(
            icon: Icon(i.icon),
            selectedIcon: Icon(i.selectedIcon, color: AppColors.primary),
            label: i.label,
          ),
      ],
    );
  }
}

class _MenuItem {
  const _MenuItem(this.label, this.route, this.icon, this.selectedIcon);

  final String label;
  final String route;
  final IconData icon;
  final IconData selectedIcon;
}