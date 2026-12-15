import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/itinerary_store.dart';
import '../main.dart' show supabase;
import '../models/itinerary.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import '../widgets/itinerary_common.dart';
import '../widgets/trip_form_fields.dart';

class ItineraryAiPage extends StatefulWidget {
  const ItineraryAiPage({super.key});

  @override
  State<ItineraryAiPage> createState() => _ItineraryAiPageState();
}

class _ItineraryAiPageState extends State<ItineraryAiPage> {
  static const _maxDays = 14;

  final _formKey = GlobalKey<FormState>();
  final _destCtrl = TextEditingController();
  final _budgetCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  DateTime? _start;
  DateTime? _end;
  int _travelers = 1;
  String _category = tripCategories.first;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _destCtrl.dispose();
    _budgetCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickStart() async {
    final today = dateOnly(DateTime.now());
    final picked = await pickTripDate(
      context,
      title: 'Tanggal berangkat',
      initial: _start,
      first: today,
      last: today.add(const Duration(days: 730)),
    );
    if (picked == null) return;
    setState(() {
      _start = picked;
      if (_end == null || _end!.isBefore(picked)) _end = picked;
      _error = null;
    });
  }

  Future<void> _pickEnd() async {
    final today = dateOnly(DateTime.now());
    final first = _start ?? today;
    final picked = await pickTripDate(
      context,
      title: 'Tanggal pulang',
      initial: _end ?? _start,
      first: first,
      last: first.add(const Duration(days: 730)),
    );
    if (picked == null) return;
    setState(() {
      _end = picked;
      _error = null;
    });
  }

  static String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Future<void> _generate() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final start = _start;
    final end = _end;
    if (start == null || end == null) {
      setState(() => _error = 'Pilih tanggal berangkat dan pulang dulu.');
      return;
    }
    if (daysBetweenInclusive(start, end) > _maxDays) {
      setState(() => _error = 'Itinerary AI maksimal $_maxDays hari.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    final navigator = Navigator.of(context);
    // Pop-up "AI sedang menyusun" selama permintaan berjalan.
    var dialogOpen = true;
    showAiGeneratingDialog(context).whenComplete(() => dialogOpen = false);
    void closeDialog() {
      if (dialogOpen && mounted) navigator.pop();
      dialogOpen = false;
    }

    try {
      final res = await supabase.functions.invoke(
        'generate-itinerary',
        body: {
          'destination': _destCtrl.text.trim(),
          'start_date': _iso(start),
          'end_date': _iso(end),
          'people_count': _travelers,
          'travel_purpose': _category,
          'budget': int.tryParse(_budgetCtrl.text) ?? 0,
          'notes': _notesCtrl.text.trim(),
        },
      );
      final id = (res.data as Map?)?['id'] as String?;
      if (id == null) throw Exception('Respons tanpa id');

      await ItineraryStore.instance.reload();
      if (!mounted) return;
      closeDialog();
      navigator.pushReplacementNamed('/itinerary/$id');
    } on FunctionException catch (e) {
      final details = e.details;
      setState(() => _error = (details is Map && details['error'] is String)
          ? details['error'] as String
          : 'Gagal menyusun itinerary (kode ${e.status}).');
    } catch (_) {
      setState(() => _error =
          'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.');
    } finally {
      closeDialog();
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final start = _start;
    final end = _end;
    return ItineraryShell(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 48),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: BackLink(
                        label: 'Itinerary Saya',
                        onPressed: () {
                          final navigator = Navigator.of(context);
                          if (navigator.canPop()) {
                            navigator.pop();
                          } else {
                            navigator.pushReplacementNamed('/itinerary');
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.auto_awesome,
                            color: AppColors.primary, size: 28),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('Susun dengan AI',
                              style: serif(size: 28, weight: FontWeight.w800)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Ceritakan rencanamu, AI akan menyusun jadwal harian '
                      'lengkap dengan perkiraan biaya. Hasilnya tetap bisa '
                      'kamu ubah.',
                      style: TextStyle(
                          color: AppColors.mutedForeground, height: 1.5),
                    ),
                    const SizedBox(height: 28),
                    TripField(
                      label: 'Destinasi',
                      child: TextFormField(
                        controller: _destCtrl,
                        enabled: !_loading,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: tripInputDecoration(
                          hint: 'mis. Yogyakarta',
                          icon: Icons.place_outlined,
                        ),
                        validator: (v) => (v == null || v.trim().length < 2)
                            ? 'Destinasi wajib diisi'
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
                              value: start,
                              enabled: !_loading,
                              onTap: _pickStart,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TripField(
                            label: 'Pulang',
                            child: TripDateField(
                              value: end,
                              enabled: !_loading,
                              onTap: _pickEnd,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (start != null && end != null)
                      Transform.translate(
                        offset: const Offset(0, -8),
                        child: Text(
                          'Durasi ${daysBetweenInclusive(start, end)} hari',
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
                        enabled: !_loading,
                        onChanged: (v) => setState(() => _travelers = v),
                      ),
                    ),
                    TripField(
                      label: 'Tujuan perjalanan',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final c in tripCategories)
                            ChoiceChip(
                              label: Text(c),
                              selected: _category == c,
                              showCheckmark: false,
                              onSelected: _loading
                                  ? null
                                  : (_) => setState(() => _category = c),
                            ),
                        ],
                      ),
                    ),
                    TripField(
                      label: 'Budget total (opsional)',
                      child: TextFormField(
                        controller: _budgetCtrl,
                        enabled: !_loading,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: tripInputDecoration(
                          hint: '5000000',
                          icon: Icons.payments_outlined,
                          prefixText: 'Rp ',
                        ),
                      ),
                    ),
                    TripField(
                      label: 'Minat / catatan (opsional)',
                      child: TextFormField(
                        controller: _notesCtrl,
                        enabled: !_loading,
                        maxLines: 3,
                        maxLength: 500,
                        decoration: tripInputDecoration(
                          hint: 'mis. suka kuliner lokal, bawa anak kecil, '
                              'tidak suka mendaki',
                        ),
                      ),
                    ),
                    if (_error != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.destructive.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(_error!,
                            style:
                                const TextStyle(color: AppColors.destructive)),
                      ),
                      const SizedBox(height: 16),
                    ],
                    const SizedBox(height: 8),
                    TripSubmitButton(
                      label: 'Susun Itinerary',
                      icon: Icons.auto_awesome,
                      onPressed: _loading ? null : _generate,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
