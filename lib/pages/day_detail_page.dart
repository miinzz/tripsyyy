import 'package:flutter/material.dart';

import '../data/itinerary_store.dart';
import '../models/itinerary.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import '../widgets/itinerary_common.dart';
import '../widgets/stop_editor_sheet.dart';

/// Rute `/itinerary/:id/day/:dayId` - rincian jadwal satu hari.
class DayDetailPage extends StatelessWidget {
  const DayDetailPage({
    super.key,
    required this.itineraryId,
    required this.dayId,
  });

  final String itineraryId;
  final String dayId;

  @override
  Widget build(BuildContext context) {
    return ItineraryShell(
      child: StoreGate(
        builder: (context, store) {
          final trip = store.byId(itineraryId);
          final day = trip?.dayById(dayId);
          if (trip == null || day == null) {
            return const NotFoundView(message: 'Jadwal hari tidak ditemukan.');
          }
          return _DayBody(trip: trip, day: day, store: store);
        },
      ),
    );
  }
}

class _DayBody extends StatelessWidget {
  const _DayBody({required this.trip, required this.day, required this.store});

  final Itinerary trip;
  final ItineraryDay day;
  final ItineraryStore store;

  void _goToDay(BuildContext context, ItineraryDay target) {
    Navigator.of(context)
        .pushReplacementNamed('/itinerary/${trip.id}/day/${target.id}');
  }

  Future<void> _addStop(BuildContext context) async {
    final result = await showStopEditor(context);
    if (result != null) store.addStop(day, result);
  }

  Future<void> _editStop(BuildContext context, Stop stop) async {
    final result = await showStopEditor(context, initial: stop);
    if (result != null) store.replaceStop(day, result);
  }

  void _deleteStop(BuildContext context, Stop stop) {
    final messenger = ScaffoldMessenger.of(context);
    final index = store.removeStop(day, stop);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('"${stop.name}" dihapus'),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () => store.insertStop(day, index, stop),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final isMd = Responsive.isMd(context);
    final index = trip.days.indexOf(day);
    final prev = index > 0 ? trip.days[index - 1] : null;
    final next = index < trip.days.length - 1 ? trip.days[index + 1] : null;
    final total = day.totalCost;
    final byCategory = day.costByCategory;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 48),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: BackLink(
            label: trip.destination,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          dateLong(day.date),
          style: serif(
            size: isMd ? 32 : 26,
            weight: FontWeight.w800,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Hari ke-${index + 1} dari ${trip.days.length}',
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.mutedForeground,
          ),
        ),
        const SizedBox(height: 16),

        // Navigasi antarhari
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: prev == null ? null : () => _goToDay(context, prev),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Sebelumnya'),
            ),
            OutlinedButton(
              onPressed: next == null ? null : () => _goToDay(context, next),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Berikutnya'),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward, size: 18),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Daftar hari',
              onSelected: (id) {
                final target = trip.dayById(id);
                if (target != null && target.id != day.id) {
                  _goToDay(context, target);
                }
              },
              itemBuilder: (_) => [
                for (final d in trip.days)
                  PopupMenuItem<String>(
                    value: d.id,
                    child: Row(
                      children: [
                        Expanded(child: Text(dayLabelUpper(d.date))),
                        if (d.id == day.id)
                          const Icon(
                            Icons.check,
                            size: 18,
                            color: AppColors.primary,
                          ),
                      ],
                    ),
                  ),
              ],
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.calendar_view_day_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Daftar hari'),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Ringkasan kondisi & anggaran harian
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: cardDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _SummaryTile(
                      icon: day.weather.icon,
                      label: 'Cuaca',
                      value: day.weather.label,
                    ),
                  ),
                  Expanded(
                    child: _SummaryTile(
                      icon: Icons.place_outlined,
                      label: 'Destinasi',
                      value: '${day.stops.length} stop',
                    ),
                  ),
                  Expanded(
                    child: _SummaryTile(
                      icon: Icons.payments_outlined,
                      label: 'Estimasi biaya',
                      value: formatRupiah(total),
                    ),
                  ),
                ],
              ),
              if (total > 0) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in StopCategory.values)
                      if ((byCategory[c] ?? 0) > 0)
                        _CategoryChip(category: c, amount: byCategory[c] ?? 0),
                  ],
                ),
                if (trip.budget > 0) ...[
                  const SizedBox(height: 12),
                  Text(
                    '${(total * 100 / trip.budget).toStringAsFixed(0)}% dari budget perjalanan (${formatRupiah(trip.budget)})',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: 32),

        // Daftar stop
        Row(
          children: [
            Expanded(
              child: Text(
                'Rencana Hari Ini',
                style: serif(size: 22, weight: FontWeight.w800, height: 1.3),
              ),
            ),
            FilledButton.icon(
              onPressed: () => _addStop(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah stop'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (day.stops.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
            decoration: cardDecoration,
            child: const Column(
              children: [
                Icon(
                  Icons.event_note_outlined,
                  size: 40,
                  color: AppColors.mutedForeground,
                ),
                SizedBox(height: 12),
                Text(
                  'Belum ada stop untuk hari ini',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 4),
                Text(
                  'Tambahkan tempat atau agenda pertamamu.',
                  style: TextStyle(color: AppColors.mutedForeground),
                ),
              ],
            ),
          )
        else ...[
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            onReorder: (oldIndex, newIndex) =>
                store.reorderStops(day, oldIndex, newIndex),
            children: [
              for (var i = 0; i < day.stops.length; i++)
                _StopTile(
                  key: ValueKey(day.stops[i].id),
                  index: i,
                  stop: day.stops[i],
                  onEdit: () => _editStop(context, day.stops[i]),
                  onDelete: () => _deleteStop(context, day.stops[i]),
                ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Tahan dan geser ikon ≡ untuk mengatur ulang urutan kunjungan.',
            style: TextStyle(fontSize: 13, color: AppColors.mutedForeground),
          ),
        ],
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.mutedForeground,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            height: 1.3,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category, required this.amount});

  final StopCategory category;
  final int amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: category.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(category.icon, size: 14, color: category.color),
          const SizedBox(width: 6),
          Text(
            '${category.label} ${formatRupiah(amount)}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: category.color,
            ),
          ),
        ],
      ),
    );
  }
}

class _StopTile extends StatelessWidget {
  const _StopTile({
    super.key,
    required this.index,
    required this.stop,
    required this.onEdit,
    required this.onDelete,
  });

  final int index;
  final Stop stop;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = stop.category;
    final time = stop.time;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: cardDecoration,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: c.color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(c.icon, size: 20, color: c.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stop.name,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    time == null
                        ? c.label
                        : '${formatTime(time)} · ${c.label}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: c.color,
                    ),
                  ),
                  if (stop.notes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      stop.notes,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  stop.cost == 0 ? 'Gratis' : formatRupiah(stop.cost),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PopupMenuButton<String>(
                      tooltip: 'Menu stop',
                      padding: EdgeInsets.zero,
                      iconSize: 20,
                      icon: const Icon(
                        Icons.more_vert,
                        color: AppColors.mutedForeground,
                      ),
                      onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Ubah')),
                        PopupMenuItem(value: 'delete', child: Text('Hapus')),
                      ],
                    ),
                    ReorderableDragStartListener(
                      index: index,
                      child: const MouseRegion(
                        cursor: SystemMouseCursors.grab,
                        child: Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.drag_handle,
                            color: AppColors.mutedForeground,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
