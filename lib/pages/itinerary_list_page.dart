import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/itinerary_card.dart';
import '../widgets/itinerary_common.dart';
import '../widgets/lazy_load.dart';

/// Rute `/itinerary` - daftar semua rencana perjalanan ("Itinerary Saya").
class ItineraryListPage extends StatelessWidget {
  const ItineraryListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isMd = Responsive.isMd(context);

    return ItineraryShell(
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            heroTag: 'fab-ai',
            tooltip: 'Susun itinerary dengan AI',
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            onPressed: () => Navigator.of(context).pushNamed('/itinerary/ai'),
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Susun dengan AI'),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'fab-new',
            tooltip: 'Buat itinerary manual',
            backgroundColor: AppColors.card,
            foregroundColor: AppColors.primary,
            shape: const CircleBorder(),
            onPressed: () => Navigator.of(context).pushNamed('/itinerary/new'),
            child: const Icon(Icons.add),
          ),
        ],
      ),
      child: StoreGate(
        builder: (context, store) {
          final items = store.items;
          return LazyLoadScrollView(
            itemCount: items.length,
            pageSize: 10,
            builder: (context, visible) => [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 32, 16, 24),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Itinerary Saya',
                        style: serif(
                          size: isMd ? 36 : 28,
                          weight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Kelola semua rencana perjalananmu di satu tempat.',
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
              // Kartu hanya dibuat saat masuk layar (lazy).
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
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
            // Ruang kosong agar kartu terakhir tidak tertutup tombol FAB.
            trailingSlivers: const [
              SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          );
        },
      ),
    );
  }
}
