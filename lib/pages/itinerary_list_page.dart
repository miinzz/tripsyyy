import 'package:flutter/material.dart';

import '../data/itinerary_store.dart';
import '../theme.dart';
import '../widgets/itinerary_card.dart';
import '../widgets/itinerary_common.dart';
import '../widgets/lazy_load.dart';

class ItineraryListPage extends StatelessWidget {
  const ItineraryListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isMd = Responsive.isMd(context);

    return ItineraryShell(
      // Tombol "+" disembunyikan saat daftar kosong: tombol "Buat itinerary"
      // di tengah layar sudah cukup, agar tidak dobel.
      floatingActionButton: ListenableBuilder(
        listenable: ItineraryStore.instance,
        builder: (context, _) {
          final store = ItineraryStore.instance;
          final hasItems = store.isLoaded && store.items.isNotEmpty;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _HoverExpandFab(
                icon: Icons.auto_awesome,
                label: 'Susun dengan AI',
                tooltip: 'Susun itinerary dengan AI',
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                onPressed: () =>
                    Navigator.of(context).pushNamed('/itinerary/ai'),
              ),
              if (hasItems) ...[
                const SizedBox(height: 12),
                _HoverExpandFab(
                  icon: Icons.add,
                  label: 'Buat',
                  tooltip: 'Buat itinerary manual',
                  backgroundColor: AppColors.card,
                  foregroundColor: AppColors.primary,
                  onPressed: () =>
                      Navigator.of(context).pushNamed('/itinerary/new'),
                ),
              ],
            ],
          );
        },
      ),
      child: StoreGate(
        builder: (context, store) {
          final items = store.items;
          return LazyLoadScrollView(
            itemCount: items.length,
            pageSize: 10,
            builder: (context, visible) => [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 32, 22, 24),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        'Itinerary Saya',
                        textAlign: TextAlign.center,
                        style: serif(
                          size: isMd ? 36 : 28,
                          weight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Kelola semua rencana perjalananmu di satu tempat.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.5,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                      if (items.isEmpty) ...[
                        const SizedBox(height: 24),
                        const EmptyItineraries(),
                      ],
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                sliver: SliverList.builder(
                  itemCount: visible,
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: ItineraryCard(
                      key: ValueKey(items[i].id),
                      itinerary: items[i],
                    ),
                  ),
                ),
              ),
            ],
            trailingSlivers: const [
              SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          );
        },
      ),
    );
  }
}

/// Tombol aksi mengambang berbentuk bulat yang melebar dengan animasi saat di-hover.
class _HoverExpandFab extends StatefulWidget {
  const _HoverExpandFab({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onPressed;

  @override
  State<_HoverExpandFab> createState() => _HoverExpandFabState();
}

class _HoverExpandFabState extends State<_HoverExpandFab> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: _hovered ? 1.0 : 0.0),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) {
            final radius = 28.0 - (12.0 * t);
            final rightPadding = 16.0 + (4.0 * t);
            final elevation = 6.0 + (2.0 * t);
            final labelOpacity = ((t - 0.15) / 0.85).clamp(0.0, 1.0);

            return Material(
              color: widget.backgroundColor,
              elevation: elevation,
              shadowColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(radius),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onPressed,
                child: SizedBox(
                  height: 56,
                  child: Padding(
                    padding: EdgeInsets.only(left: 16, right: rightPadding),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.icon,
                          size: 24,
                          color: widget.foregroundColor,
                        ),
                        ClipRect(
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            widthFactor: t,
                            child: Opacity(
                              opacity: labelOpacity,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 10),
                                child: Text(
                                  widget.label,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                    color: widget.foregroundColor,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0.1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
