import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/itinerary_store.dart';
import '../models/itinerary.dart';
import '../theme.dart';
import '../utils/formatters.dart';

/// Menampilkan lembar isian stop. Mengembalikan [Stop] hasil isian,
/// atau null bila dibatalkan. Bila [initial] diberikan, id-nya dipertahankan.
Future<Stop?> showStopEditor(BuildContext context, {Stop? initial}) {
  return showModalBottomSheet<Stop>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 560),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _StopEditorSheet(initial: initial),
  );
}

class _StopEditorSheet extends StatefulWidget {
  const _StopEditorSheet({this.initial});

  final Stop? initial;

  @override
  State<_StopEditorSheet> createState() => _StopEditorSheetState();
}

class _StopEditorSheetState extends State<_StopEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _costCtrl;
  late final TextEditingController _notesCtrl;
  TimeOfDay? _time;
  late StopCategory _category;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final s = widget.initial;
    _nameCtrl = TextEditingController(text: s?.name ?? '');
    _costCtrl = TextEditingController(
      text: (s != null && s.cost > 0) ? s.cost.toString() : '',
    );
    _notesCtrl = TextEditingController(text: s?.notes ?? '');
    _time = s?.time;
    _category = s?.category ?? StopCategory.activity;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _costCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 9, minute: 0),
      helpText: 'Jam kunjungan',
    );
    if (picked != null) setState(() => _time = picked);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      Stop(
        id: widget.initial?.id ?? ItineraryStore.instance.newId('s'),
        name: _nameCtrl.text.trim(),
        time: _time,
        notes: _notesCtrl.text.trim(),
        cost: int.tryParse(_costCtrl.text) ?? 0,
        category: _category,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isEdit ? 'Ubah Stop' : 'Tambah Stop',
              style: serif(size: 22, weight: FontWeight.w800, height: 1.3),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameCtrl,
              autofocus: !_isEdit,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nama lokasi / aktivitas',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _pickTime,
              borderRadius: BorderRadius.circular(4),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Jam',
                  border: const OutlineInputBorder(),
                  suffixIcon: _time == null
                      ? const Icon(Icons.schedule_outlined, size: 18)
                      : IconButton(
                          tooltip: 'Hapus jam',
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => setState(() => _time = null),
                        ),
                ),
                child: Text(
                  _time == null ? 'Belum diatur' : formatTime(_time!),
                  style: TextStyle(
                    fontSize: 16,
                    color: _time == null
                        ? AppColors.mutedForeground
                        : AppColors.foreground,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Kategori biaya',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in StopCategory.values)
                  ChoiceChip(
                    avatar: Icon(c.icon, size: 18, color: c.color),
                    label: Text(c.label),
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _costCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 12,
              decoration: const InputDecoration(
                labelText: 'Estimasi biaya',
                prefixText: 'Rp ',
                counterText: '',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesCtrl,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _save, child: const Text('Simpan')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
