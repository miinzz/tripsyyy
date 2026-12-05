import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/itinerary_store.dart';
import '../main.dart' show supabase;
import '../models/itinerary.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import '../widgets/itinerary_common.dart';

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

  DateTimeRange? _dates;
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

  Future<void> _pickDates() async {
    final today = dateOnly(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 730)),
      initialDateRange: _dates,
      helpText: 'Pilih tanggal perjalanan',
    );
    if (picked != null) setState(() => _dates = picked);
  }

  static String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Future<void> _generate() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final dates = _dates;
    if (dates == null) {
      setState(() => _error = 'Pilih tanggal perjalanan dulu.');
      return;
    }
    if (daysBetweenInclusive(dates.start, dates.end) > _maxDays) {
      setState(() => _error = 'Itinerary AI maksimal $_maxDays hari.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    final navigator = Navigator.of(context);
    try {
      final res = await supabase.functions.invoke(
        'generate-itinerary',
        body: {
          'destination': _destCtrl.text.trim(),
          'start_date': _iso(dates.start),
          'end_date': _iso(dates.end),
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
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dates = _dates;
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
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _destCtrl,
                      enabled: !_loading,
                      textCapitalization: TextCapitalization.words,
                      decoration: _input('Destinasi', Icons.place_outlined,
                          hint: 'mis. Yogyakarta'),
                      validator: (v) => (v == null || v.trim().length < 2)
                          ? 'Destinasi wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    InkWell(
                      onTap: _loading ? null : _pickDates,
                      borderRadius: BorderRadius.circular(10),
                      child: InputDecorator(
                        decoration: _input(
                            'Tanggal perjalanan', Icons.date_range_outlined),
                        child: Text(
                          dates == null
                              ? 'Pilih tanggal'
                              : '${dateShort(dates.start)} - '
                                  '${dateShort(dates.end)} '
                                  '(${daysBetweenInclusive(dates.start, dates.end)} hari)',
                          style: TextStyle(
                            color: dates == null
                                ? AppColors.mutedForeground
                                : AppColors.foreground,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    InputDecorator(
                      decoration:
                          _input('Jumlah peserta', Icons.group_outlined),
                      child: Row(
                        children: [
                          Text('$_travelers orang'),
                          const Spacer(),
                          IconButton(
                            tooltip: 'Kurangi',
                            onPressed: _loading || _travelers <= 1
                                ? null
                                : () => setState(() => _travelers--),
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          IconButton(
                            tooltip: 'Tambah',
                            onPressed: _loading || _travelers >= 50
                                ? null
                                : () => setState(() => _travelers++),
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in tripCategories)
                          ChoiceChip(
                            label: Text(c),
                            selected: _category == c,
                            onSelected: _loading
                                ? null
                                : (_) => setState(() => _category = c),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _budgetCtrl,
                      enabled: !_loading,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _input(
                          'Budget total (opsional)', Icons.payments_outlined,
                          hint: 'mis. 5000000'),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _notesCtrl,
                      enabled: !_loading,
                      maxLines: 3,
                      maxLength: 500,
                      decoration: _input(
                          'Minat / catatan (opsional)', Icons.notes_outlined,
                          hint: 'mis. suka kuliner lokal, bawa anak kecil, '
                              'tidak suka mendaki'),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.destructive.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(_error!,
                            style:
                                const TextStyle(color: AppColors.destructive)),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: _loading ? null : _generate,
                        icon: _loading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.auto_awesome),
                        label: Text(_loading
                            ? 'AI sedang menyusun... (bisa sampai 1 menit)'
                            : 'Susun Itinerary'),
                      ),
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

  InputDecoration _input(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    );
  }
}
