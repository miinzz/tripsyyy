import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/itinerary_store.dart';
import '../models/itinerary.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import '../widgets/itinerary_common.dart';

/// Rute `/itinerary/new` (buat baru) dan `/itinerary/:id/edit` (ubah).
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
    final picked = await showDatePicker(
      context: context,
      initialDate: _start ?? dateOnly(DateTime.now()),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Tanggal berangkat',
    );
    if (picked == null) return;
    setState(() {
      _start = dateOnly(picked);
      if (_end == null || _end!.isBefore(_start!)) _end = _start;
    });
  }

  Future<void> _pickEnd() async {
    final first = _start ?? DateTime(2000);
    final picked = await showDatePicker(
      context: context,
      initialDate: _end ?? _start ?? dateOnly(DateTime.now()),
      firstDate: first,
      lastDate: DateTime(2100),
      helpText: 'Tanggal pulang',
    );
    if (picked == null) return;
    setState(() => _end = dateOnly(picked));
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
    final isSm = Responsive.isSm(context);

    final startField = _DateField(
      label: 'Tanggal berangkat',
      value: _start,
      onTap: _pickStart,
      error: _submitted && _start == null ? 'Pilih tanggal berangkat' : null,
    );
    final endField = _DateField(
      label: 'Tanggal pulang',
      value: _end,
      onTap: _pickEnd,
      error: _submitted && _end == null ? 'Pilih tanggal pulang' : null,
    );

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
          const SizedBox(height: 24),
          TextFormField(
            controller: _destCtrl,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Lokasi tujuan',
              hintText: 'Contoh: Indonesia, Jawa Tengah',
              prefixIcon: Icon(Icons.location_on_outlined),
              border: OutlineInputBorder(),
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Lokasi tujuan wajib diisi'
                : null,
          ),
          const SizedBox(height: 16),
          if (isSm)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: startField),
                const SizedBox(width: 16),
                Expanded(child: endField),
              ],
            )
          else ...[
            startField,
            const SizedBox(height: 16),
            endField,
          ],
          if (_start != null && _end != null) ...[
            const SizedBox(height: 8),
            Text(
              'Durasi ${daysBetweenInclusive(_start!, _end!)} hari',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.mutedForeground,
              ),
            ),
          ],
          const SizedBox(height: 24),
          const _FieldLabel('Jumlah peserta'),
          Row(
            children: [
              IconButton.outlined(
                tooltip: 'Kurangi',
                onPressed:
                    _travelers > 1 ? () => setState(() => _travelers--) : null,
                icon: const Icon(Icons.remove),
              ),
              SizedBox(
                width: 64,
                child: Text(
                  '$_travelers',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton.outlined(
                tooltip: 'Tambah',
                onPressed:
                    _travelers < 50 ? () => setState(() => _travelers++) : null,
                icon: const Icon(Icons.add),
              ),
              const SizedBox(width: 12),
              const Text(
                'orang',
                style: TextStyle(color: AppColors.mutedForeground),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const _FieldLabel('Kategori perjalanan'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in tripCategories)
                ChoiceChip(
                  label: Text(c),
                  selected: _category == c,
                  onSelected: (_) => setState(() => _category = c),
                ),
            ],
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _budgetCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 12,
            decoration: const InputDecoration(
              labelText: 'Budget (opsional)',
              prefixText: 'Rp ',
              counterText: '',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('Batal'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _submit,
                child: Text(_isEdit ? 'Simpan Perubahan' : 'Simpan Itinerary'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
    this.error,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onTap;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          errorText: error,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(
          value == null ? 'Pilih tanggal' : dateShort(value!),
          style: TextStyle(
            fontSize: 16,
            color: value == null
                ? AppColors.mutedForeground
                : AppColors.foreground,
          ),
        ),
      ),
    );
  }
}
