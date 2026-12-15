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
    final index = trip.days.indexOf(day);
    final total = day.totalCost;
    final byCategory = day.costByCategory;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 48),
      children: [
        PageHeader(
          title: dateLong(day.date),
          subtitle: 'Hari ke-${index + 1} dari ${trip.days.length}',
          backLabel: trip.destination,
          onBack: () => Navigator.of(context).maybePop(),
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

        // Ringkasan hari dalam bentuk bento: dua kartu kecil + kartu biaya.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _BentoStat(
                  icon: day.weather.icon,
                  label: 'Cuaca',
                  value: day.weather.label,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _BentoStat(
                  icon: Icons.place_outlined,
                  label: 'Destinasi',
                  value: '${day.stops.length} stop',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _BentoCost(
          total: total,
          budget: trip.budget,
          byCategory: byCategory,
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

class _BentoStat extends StatelessWidget {
  const _BentoStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: AppColors.primary),
          ),
          const SizedBox(height: 14),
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
              fontSize: 16,
              height: 1.3,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _BentoCost extends StatelessWidget {
  const _BentoCost({
    required this.total,
    required this.budget,
    required this.byCategory,
  });

  final int total;
  final int budget;
  final Map<StopCategory, int> byCategory;

  @override
  Widget build(BuildContext context) {
    final share = budget > 0 ? (total / budget).clamp(0.0, 1.0) : 0.0;
    final categories = [
      for (final c in StopCategory.values)
        if ((byCategory[c] ?? 0) > 0) c,
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.payments_outlined, size: 18, color: AppColors.sky),
              SizedBox(width: 8),
              Text(
                'Estimasi biaya',
                style: TextStyle(fontSize: 13, color: AppColors.white70),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            formatRupiah(total),
            style: const TextStyle(
              fontSize: 26,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          if (budget > 0) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: share,
                minHeight: 6,
                backgroundColor: AppColors.white10,
                valueColor: const AlwaysStoppedAnimation(AppColors.sky),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${(total * 100 / budget).toStringAsFixed(0)}% dari budget '
              '${formatRupiah(budget)}',
              style: const TextStyle(fontSize: 12, color: AppColors.white70),
            ),
          ],
          if (categories.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.white10),
            const SizedBox(height: 12),
            for (final c in categories)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Icon(c.icon, size: 18, color: AppColors.skyLight),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        c.label,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.white80,
                        ),
                      ),
                    ),
                    Text(
                      formatRupiah(byCategory[c] ?? 0),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
          ],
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Jam dibuat menonjol: pil berwarna dengan ikon jam.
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
                    const SizedBox(height: 6),
                  ],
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
