import 'package:flutter/material.dart';

import '../models/itinerary.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import 'itinerary_common.dart';

/// Kartu ringkas satu perjalanan pada halaman "Itinerary Saya".
class ItineraryCard extends StatelessWidget {
  const ItineraryCard({super.key, required this.itinerary});

  final Itinerary itinerary;

  @override
  Widget build(BuildContext context) {
    final t = itinerary;

    return Material(
      color: AppColors.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: () => Navigator.of(context).pushNamed('/itinerary/${t.id}'),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.destination,
                      style: const TextStyle(
                        fontSize: 18,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                        color: AppColors.foreground,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      children: [
                        MetaItem(
                          icon: Icons.calendar_today_outlined,
                          text:
                              '${dayMonthShort(t.startDate)} → ${dayMonthShort(t.endDate)} · ${t.durationDays} hari',
                        ),
                        MetaItem(
                          icon: Icons.group_outlined,
                          text: '${t.travelers}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: AppColors.mutedForeground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tampilan saat belum ada itinerary.
class EmptyItineraries extends StatelessWidget {
  const EmptyItineraries({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: cardDecoration,
      child: Column(
        children: [
          const Icon(Icons.luggage_outlined,
              size: 48, color: AppColors.mutedForeground),
          const SizedBox(height: 12),
          const Text(
            'Belum ada itinerary',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Ketuk tombol + untuk membuat rencana perjalanan pertamamu.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.mutedForeground),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pushNamed('/itinerary/new'),
            icon: const Icon(Icons.add),
            label: const Text('Buat itinerary'),
          ),
        ],
      ),
    );
  }
}
