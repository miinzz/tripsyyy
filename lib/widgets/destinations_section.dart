import 'package:flutter/material.dart';

import '../data/explore_destinations.dart';
import '../data/explore_store.dart';
import '../theme.dart';
import 'app_container.dart';
import 'explore_card.dart';

/// Bagian "Destinasi Favorit" di Beranda: 4 destinasi teratas dari
/// database (sama dengan menu Jelajahi). Selama data belum termuat / gagal,
/// dipakai data lokal `explore_destinations.dart` agar bagian ini tidak
/// kosong.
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
                final source = store.isLoaded && store.items.isNotEmpty
                    ? store.items
                    : exploreDestinations;
                // Baris selalu penuh: HP 2x2, tablet 3, desktop 4.
                final cols = ExploreGrid.columns(context);
                final items = source.take(cols == 3 ? 3 : 4).toList();

                return LayoutBuilder(
                  builder: (context, constraints) => GridView.builder(
                    gridDelegate: ExploreGrid.delegate(
                      context,
                      constraints.maxWidth,
                    ),
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    itemBuilder: (context, i) => ExploreCard(
                      key: ValueKey(items[i].slug),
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
