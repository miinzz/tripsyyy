import 'package:flutter/material.dart';

import '../data/itinerary_store.dart';
import '../models/itinerary.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import '../widgets/itinerary_common.dart';
import '../widgets/stop_editor_sheet.dart';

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

        _DayStrip(
          days: trip.days,
          selectedId: day.id,
          onSelect: (d) {
            if (d.id != day.id) _goToDay(context, d);
          },
        ),
        const SizedBox(height: 20),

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

        Row(
          children: [
            Expanded(
              child: Text(
                'Rencana Hari Ini',
                style: serif(size: 22, weight: FontWeight.w800, height: 1.3),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _addStop(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah'),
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
        color: category.color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(category.icon, size: 14, color: category.ink),
          const SizedBox(width: 6),
          Text(
            '${category.label} ${formatRupiah(amount)}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: category.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Deretan tanggal per hari yang bisa digeser; hari aktif disorot biru.
class _DayStrip extends StatefulWidget {
  const _DayStrip({
    required this.days,
    required this.selectedId,
    required this.onSelect,
  });

  final List<ItineraryDay> days;
  final String selectedId;
  final ValueChanged<ItineraryDay> onSelect;

  static const tileWidth = 60.0;
  static const gap = 10.0;

  @override
  State<_DayStrip> createState() => _DayStripState();
}

class _DayStripState extends State<_DayStrip> {
  static const _weekdays = ['sen', 'sel', 'rab', 'kam', 'jum', 'sab', 'min'];

  late final ScrollController _controller;

  @override
  void initState() {
    super.initState();
    final i = widget.days.indexWhere((d) => d.id == widget.selectedId);
    // Mulai dengan hari aktif kira-kira di tengah.
    final offset =
        (i - 2).clamp(0, widget.days.length) * (_DayStrip.tileWidth + _DayStrip.gap);
    _controller = ScrollController(initialScrollOffset: offset.toDouble());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 72,
      child: ListView.separated(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        itemCount: widget.days.length,
        separatorBuilder: (_, __) => const SizedBox(width: _DayStrip.gap),
        itemBuilder: (context, i) {
          final d = widget.days[i];
          final selected = d.id == widget.selectedId;
          return Material(
            color: selected ? AppColors.primary : AppColors.muted,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => widget.onSelect(d),
              child: SizedBox(
                width: _DayStrip.tileWidth,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${d.date.day}',
                      style: TextStyle(
                        fontSize: 20,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        color: selected ? Colors.white : AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _weekdays[d.date.weekday - 1],
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: selected
                            ? Colors.white.withValues(alpha: 0.85)
                            : AppColors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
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
                color: c.color.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: Icon(c.icon, size: 20, color: c.ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Jam dibuat menonjol: pil berwarna dengan ikon jam.
                  Row(
                    children: [
                      if (time != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: c.ink,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.schedule_rounded,
                                  size: 14, color: Colors.white),
                              const SizedBox(width: 4),
                              Text(
                                formatTime(time),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        c.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          stop.name,
                          style: const TextStyle(
                            fontSize: 16,
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 32,
                        height: 24,
                        child: PopupMenuButton<String>(
                          tooltip: 'Menu stop',
                          padding: EdgeInsets.zero,
                          iconSize: 20,
                          icon: const Icon(
                            Icons.more_vert,
                            color: AppColors.mutedForeground,
                          ),
                          onSelected: (v) =>
                              v == 'edit' ? onEdit() : onDelete(),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Ubah')),
                            PopupMenuItem(
                                value: 'delete', child: Text('Hapus')),
                          ],
                        ),
                      ),
                      ReorderableDragStartListener(
                        index: index,
                        child: const MouseRegion(
                          cursor: SystemMouseCursors.grab,
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 2),
                            child: Icon(
                              Icons.drag_handle,
                              size: 22,
                              color: AppColors.mutedForeground,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (stop.notes.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      stop.notes,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: AppColors.border),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Text(
                        'Biaya',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        stop.cost == 0 ? 'Gratis' : formatRupiah(stop.cost),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
