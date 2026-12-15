import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/itinerary_store.dart';
import '../models/itinerary.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import '../widgets/itinerary_common.dart';
import '../widgets/trip_form_fields.dart';

class ItineraryFormPage extends StatelessWidget {
  const ItineraryFormPage({super.key, this.itineraryId});

  final String? itineraryId;

  @override
  Widget build(BuildContext context) {
    return ItineraryShell(
      child: StoreGate(
        builder: (context, store) {
          Itinerary? initial;
          if (itineraryId != null) {
            initial = store.byId(itineraryId!);
            if (initial == null) {
              return const NotFoundView(message: 'Itinerary tidak ditemukan.');
            }
          }
          return _ItineraryForm(initial: initial, store: store);
        },
      ),
    );
  }
}

class _ItineraryForm extends StatefulWidget {
  const _ItineraryForm({required this.initial, required this.store});

  final Itinerary? initial;
  final ItineraryStore store;

  @override
  State<_ItineraryForm> createState() => _ItineraryFormState();
}

class _ItineraryFormState extends State<_ItineraryForm> {
  static const _maxDays = 60;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _destCtrl;
  late final TextEditingController _budgetCtrl;
  DateTime? _start;
  DateTime? _end;
  late int _travelers;
  late String _category;
  bool _submitted = false;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final t = widget.initial;
    _destCtrl = TextEditingController(text: t?.destination ?? '');
    _budgetCtrl = TextEditingController(
      text: (t != null && t.budget > 0) ? t.budget.toString() : '',
    );
    _start = t?.startDate;
    _end = t?.endDate;
    _travelers = t?.travelers ?? 1;
    _category = t?.category ?? tripCategories.first;
  }

  @override
  void dispose() {
    _destCtrl.dispose();
    _budgetCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickStart() async {
    final picked = await pickTripDate(
      context,
      title: 'Tanggal berangkat',
      initial: _start ?? dateOnly(DateTime.now()),
      first: DateTime(2000),
      last: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _start = picked;
      if (_end == null || _end!.isBefore(picked)) _end = picked;
    });
  }

  Future<void> _pickEnd() async {
    final picked = await pickTripDate(
      context,
      title: 'Tanggal pulang',
      initial: _end ?? _start ?? dateOnly(DateTime.now()),
      first: _start ?? DateTime(2000),
      last: DateTime(2100),
    );
    if (picked == null) return;
    setState(() => _end = picked);
  }

  Future<void> _submit() async {
    setState(() => _submitted = true);
    final formOk = _formKey.currentState!.validate();
    final start = _start;
    final end = _end;
    if (!formOk || start == null || end == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    if (daysBetweenInclusive(start, end) > _maxDays) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Durasi perjalanan maksimal 60 hari')),
      );
      return;
    }

    final destination = _destCtrl.text.trim();
    final budget = int.tryParse(_budgetCtrl.text) ?? 0;
    final initial = widget.initial;

    if (initial == null) {
      final trip = Itinerary(
        id: widget.store.newId('t'),
        destination: destination,
        startDate: start,
        endDate: end,
        travelers: _travelers,
        category: _category,
        budget: budget,
        days: Itinerary.buildDays(start, end),
      );
      widget.store.add(trip);
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text('Itinerary "$destination" berhasil dibuat')),
      );
      return;
    }

    final newDays = Itinerary.buildDays(start, end, existing: initial.days);
    final keptIds = {for (final d in newDays) d.id};
    final lost = initial.days
        .where((d) => !keptIds.contains(d.id) && d.stops.isNotEmpty)
        .length;
    if (lost > 0) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Hapus jadwal di luar tanggal baru?'),
          content: Text(
            '$lost hari yang berisi stop berada di luar rentang tanggal baru '
            'dan akan ikut dihapus.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.destructive,
              ),
              child: const Text('Lanjutkan'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    initial
      ..destination = destination
      ..startDate = start
      ..endDate = end
      ..travelers = _travelers
      ..category = _category
      ..budget = budget
      ..days = newDays;
    widget.store.update(initial);
    navigator.pop();
    messenger.showSnackBar(
      const SnackBar(content: Text('Perubahan disimpan')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMd = Responsive.isMd(context);

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 48),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: BackLink(
              label: _isEdit ? 'Kembali' : 'Itinerary Saya',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _isEdit ? 'Ubah Itinerary' : 'Itinerary Baru',
            style: serif(
              size: isMd ? 36 : 28,
              weight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 28),
          TripField(
            label: 'Lokasi tujuan',
            child: TextFormField(
              controller: _destCtrl,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              decoration: tripInputDecoration(
                hint: 'Contoh: Jawa Tengah',
                icon: Icons.location_on_outlined,
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Lokasi tujuan wajib diisi'
                  : null,
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TripField(
                  label: 'Berangkat',
                  child: TripDateField(
                    value: _start,
                    onTap: _pickStart,
                    error: _submitted && _start == null
                        ? 'Pilih tanggal'
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TripField(
                  label: 'Pulang',
                  child: TripDateField(
                    value: _end,
                    onTap: _pickEnd,
                    error:
                        _submitted && _end == null ? 'Pilih tanggal' : null,
                  ),
                ),
              ),
            ],
          ),
          if (_start != null && _end != null)
            Transform.translate(
              offset: const Offset(0, -8),
              child: Text(
                'Durasi ${daysBetweenInclusive(_start!, _end!)} hari',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.mutedForeground,
                ),
              ),
            ),
          TripField(
            label: 'Jumlah peserta',
            child: TripCounter(
              value: _travelers,
              onChanged: (v) => setState(() => _travelers = v),
            ),
          ),
          TripField(
            label: 'Kategori perjalanan',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in tripCategories)
                  ChoiceChip(
                    label: Text(c),
                    selected: _category == c,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _category = c),
                  ),
              ],
            ),
          ),
          TripField(
            label: 'Budget (opsional)',
            child: TextFormField(
              controller: _budgetCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 12,
              decoration: tripInputDecoration(
                hint: '5000000',
                icon: Icons.payments_outlined,
                prefixText: 'Rp ',
              ).copyWith(counterText: ''),
            ),
          ),
          const SizedBox(height: 8),
          TripSubmitButton(
            label: _isEdit ? 'Simpan Perubahan' : 'Simpan Itinerary',
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
