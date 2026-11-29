import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/itinerary_card.dart';
import '../widgets/itinerary_common.dart';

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
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 32, 16, 112),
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
              const SizedBox(height: 24),
              if (items.isEmpty)
                const EmptyItineraries()
              else
                for (final t in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: ItineraryCard(itinerary: t),
                  ),
            ],
          );
        },
      ),
    );
  }
}
