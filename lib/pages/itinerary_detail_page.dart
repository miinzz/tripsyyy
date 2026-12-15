import 'package:flutter/material.dart';

import '../data/itinerary_store.dart';
import '../models/itinerary.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import '../widgets/budget_summary_card.dart';
import '../widgets/itinerary_common.dart';

class ItineraryDetailPage extends StatelessWidget {
  const ItineraryDetailPage({super.key, required this.itineraryId});

  final String itineraryId;

  @override
  Widget build(BuildContext context) {
    return ItineraryShell(
      child: StoreGate(
        builder: (context, store) {
          final trip = store.byId(itineraryId);
          if (trip == null) {
            return const NotFoundView(message: 'Itinerary tidak ditemukan.');
          }
          return _DetailBody(trip: trip, store: store);
        },
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.trip, required this.store});

  final Itinerary trip;
  final ItineraryStore store;

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus itinerary?'),
        content: Text(
          '"${trip.destination}" beserta seluruh jadwal hariannya akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.destructive),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final id = trip.id;
    final name = trip.destination;
    Navigator.of(context).pop();
    Future<void>.delayed(
      const Duration(milliseconds: 350),
      () => store.remove(id),
    );
    messenger.showSnackBar(SnackBar(content: Text('"$name" dihapus')));
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 0),
          sliver: SliverList.list(
            children: [
              PageHeader(
                title: trip.destination,
                backLabel: 'Itinerary Saya',
                onBack: () => Navigator.of(context).maybePop(),
                below: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    MetaItem(
                      icon: Icons.calendar_today_outlined,
                      text:
                          '${dayMonthShort(trip.startDate)} → ${dayMonthShort(trip.endDate)}',
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        trip.category,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                trailing: PopupMenuButton<String>(
                  tooltip: 'Menu itinerary',
                  onSelected: (value) {
                    if (value == 'edit') {
                      Navigator.of(context)
                          .pushNamed('/itinerary/${trip.id}/edit');
                    } else if (value == 'delete') {
                      _confirmDelete(context);
                    }
                  },
                  itemBuilder: (_) => [
                    menuAction(
                      value: 'edit',
                      icon: Icons.edit_outlined,
                      label: 'Ubah itinerary',
                    ),
                    menuAction(
                      value: 'delete',
                      icon: Icons.delete_outline,
                      label: 'Hapus itinerary',
                      destructive: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Durasi perjalanan',
                      value: '${trip.durationDays}',
                      unit: 'hari',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      label: 'Jumlah peserta',
                      value: '${trip.travelers}',
                      unit: 'orang',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              BudgetSummaryCard(trip: trip),
              const SizedBox(height: 32),
              Text(
                'Jadwal Harian',
                style: serif(size: 22, weight: FontWeight.w800, height: 1.3),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 48),
          sliver: SliverList.builder(
            itemCount: trip.days.length,
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _DayCard(trip: trip, day: trip.days[i]),
            ),
          ),
        ),
      ],
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.trip, required this.day});

  final Itinerary trip;
  final ItineraryDay day;

  @override
  Widget build(BuildContext context) {
    final stopCount = day.stops.length;

    return Material(
      color: AppColors.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: () => Navigator.of(context)
            .pushNamed('/itinerary/${trip.id}/day/${day.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              SizedBox(
                width: 52,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      weekdayShort(day.date).toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    Text(
                      '${day.date.day}',
                      style: serif(
                        size: 26,
                        weight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    Text(
                      monthShort(day.date).toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 48,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                color: AppColors.border,
              ),
              // Cuaca di atas, jumlah stop di bawahnya.
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MetaItem(icon: day.weather.icon, text: day.weather.label),
                    const SizedBox(height: 4),
                    MetaItem(
                      icon: Icons.place_outlined,
                      text: '$stopCount stop',
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatRupiah(day.totalCost),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.mutedForeground),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu angka besar: label kecil di atas, angka tebal + satuan.
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.unit,
  });

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.mutedForeground,
            ),
          ),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    fontSize: 34,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextSpan(
                  text: ' $unit',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            style: const TextStyle(color: AppColors.navy),
          ),
        ],
      ),
    );
  }
}
