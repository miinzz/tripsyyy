import 'package:flutter/material.dart';

import '../data/explore_store.dart';
import '../theme.dart';
import 'app_container.dart';
import 'explore_card.dart';
import 'explore_state_views.dart';

/// Bagian "Destinasi Favorit" di Beranda: destinasi pilihan teratas
/// (`featuredPlaces`), datanya langsung dari Wikipedia.
class DestinationsSection extends StatefulWidget {
  const DestinationsSection({super.key});

  @override
  State<DestinationsSection> createState() => _DestinationsSectionState();
}

class _DestinationsSectionState extends State<DestinationsSection> {
  @override
  void initState() {
    super.initState();
    ExploreStore.instance.load();
  }

  @override
  Widget build(BuildContext context) {
    final isMd = Responsive.isMd(context);

    return Container(
      width: double.infinity,
      color: AppColors.background,
      padding: EdgeInsets.symmetric(vertical: isMd ? 96 : 40),
      child: AppContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'POPULER',
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.43,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Destinasi Favorit',
                        style: serif(
                          size: isMd ? 48 : 26,
                          weight: FontWeight.w800,
                          height: isMd ? 1.0 : 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).pushNamed('/explore'),
                    child: Text(
                      'Lihat semua →',
                      style: TextStyle(
                        fontSize: isMd ? 16 : 14,
                        height: 1.5,
                        fontWeight: isMd ? FontWeight.w400 : FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: isMd ? 48 : 20),
            ListenableBuilder(
              listenable: ExploreStore.instance,
              builder: (context, _) {
                final store = ExploreStore.instance;
                if (!store.isLoaded && store.error != null) {
                  return ExploreLoadError(
                    message: store.error!,
                    onRetry: () => store.load(force: true),
                  );
                }
                // Baris selalu penuh: HP 2x2, tablet 3, desktop 4.
                final cols = ExploreGrid.columns(context);
                final count = cols == 3 ? 3 : 4;
                final items = store.featured.take(count).toList();
                final loading = !store.isLoaded;

                return LayoutBuilder(
                  builder: (context, constraints) => GridView.builder(
                    gridDelegate: ExploreGrid.delegate(
                      context,
                      constraints.maxWidth,
                    ),
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: loading ? count : items.length,
                    itemBuilder: (context, i) => loading
                        ? const _CardSkeleton()
                        : ExploreCard(
                            key: ValueKey(items[i].pageId),
                            destination: items[i],
                          ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Kerangka kartu selagi data Wikipedia dimuat.
class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget bar(double widthFactor, double height) => FractionallySizedBox(
          widthFactor: widthFactor,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: AppColors.muted,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Expanded(child: ColoredBox(color: AppColors.muted)),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(0.75, 14),
                const SizedBox(height: 8),
                bar(0.55, 10),
                const SizedBox(height: 8),
                bar(0.35, 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
