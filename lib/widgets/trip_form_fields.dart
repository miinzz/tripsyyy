import 'package:flutter/material.dart';

import '../theme.dart';
import '../utils/formatters.dart';

/// Komponen form perjalanan (Itinerary Baru & Susun dengan AI):
/// label di atas field, field berlatar lembut tanpa garis tepi.

const _fieldFill = Color(0xFFF8FAFC);
final _fieldRadius = BorderRadius.circular(14);

InputDecoration tripInputDecoration({
  String? hint,
  IconData? icon,
  String? prefixText,
  String? errorText,
  Widget? suffixIcon,
}) {
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: _fieldRadius,
        borderSide: BorderSide(color: c, width: w),
      );

  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 15),
    prefixIcon: icon == null ? null : Icon(icon, size: 20),
    prefixIconColor: AppColors.mutedForeground,
    prefixText: prefixText,
    suffixIcon: suffixIcon,
    errorText: errorText,
    filled: true,
    fillColor: _fieldFill,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: border(AppColors.border),
    enabledBorder: border(AppColors.border),
    disabledBorder: border(AppColors.border),
    focusedBorder: border(AppColors.primary, 1.5),
    errorBorder: border(AppColors.destructive),
    focusedErrorBorder: border(AppColors.destructive, 1.5),
  );
}

class TripFieldLabel extends StatelessWidget {
  const TripFieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.foreground,
        ),
      ),
    );
  }
}

/// Label + field yang jaraknya seragam dengan field berikutnya.
class TripField extends StatelessWidget {
  const TripField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [TripFieldLabel(label), child],
      ),
    );
  }
}

/// Field tanggal: membuka kalender sebagai pop-up (dialog), bukan layar penuh.
class TripDateField extends StatelessWidget {
  const TripDateField({
    super.key,
    required this.value,
    required this.onTap,
    this.error,
    this.enabled = true,
  });

  final DateTime? value;
  final VoidCallback onTap;
  final String? error;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: _fieldRadius,
      child: InputDecorator(
        decoration: tripInputDecoration(
          icon: Icons.calendar_today_outlined,
          errorText: error,
        ),
        child: Text(
          value == null ? 'Pilih tanggal' : dateShort(value!),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 15,
            color: value == null
                ? const Color(0xFF94A3B8)
                : AppColors.foreground,
          ),
        ),
      ),
    );
  }
}

/// Membuka kalender pop-up. Mengembalikan tanggal (tanpa jam) atau null.
Future<DateTime?> pickTripDate(
  BuildContext context, {
  required String title,
  DateTime? initial,
  required DateTime first,
  required DateTime last,
}) async {
  var init = initial ?? first;
  if (init.isBefore(first)) init = first;
  if (init.isAfter(last)) init = last;
  final picked = await showDatePicker(
    context: context,
    initialDate: init,
    firstDate: first,
    lastDate: last,
    helpText: title,
    cancelText: 'Batal',
    confirmText: 'Pilih',
    initialEntryMode: DatePickerEntryMode.calendarOnly,
  );
  return picked == null ? null : dateOnly(picked);
}

/// Penghitung jumlah dalam kotak: "- 2 +".
class TripCounter extends StatelessWidget {
  const TripCounter({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 50,
    this.unit = 'orang',
    this.enabled = true,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;
  final String unit;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      decoration: BoxDecoration(
        color: _fieldFill,
        borderRadius: _fieldRadius,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.group_outlined,
              size: 20, color: AppColors.mutedForeground),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '$value $unit',
              style: const TextStyle(fontSize: 15),
            ),
          ),
          // Chevron atas = tambah, chevron bawah = kurang.
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StepButton(
                icon: Icons.keyboard_arrow_up_rounded,
                tooltip: 'Tambah',
                onTap:
                    enabled && value < max ? () => onChanged(value + 1) : null,
              ),
              _StepButton(
                icon: Icons.keyboard_arrow_down_rounded,
                tooltip: 'Kurangi',
                onTap:
                    enabled && value > min ? () => onChanged(value - 1) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.tooltip, this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(icon, size: 28),
      color: AppColors.primary,
      disabledColor: AppColors.border,
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 44, height: 28),
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
  }
}

/// Tombol utama lebar penuh di bawah form.
class TripSubmitButton extends StatelessWidget {
  const TripSubmitButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    );
    if (icon == null) {
      return FilledButton(
          onPressed: onPressed, style: style, child: Text(label));
    }
    return FilledButton.icon(
      onPressed: onPressed,
      style: style,
      icon: Icon(icon, size: 20),
      label: Text(label),
    );
  }
}

/// Pop-up selama AI menyusun itinerary. Tidak bisa ditutup manual;
/// tutup dengan `Navigator.pop` dari pemanggil.
Future<void> showAiGeneratingDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: const Padding(
          padding: EdgeInsets.fromLTRB(28, 32, 28, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: AppColors.primary,
                        backgroundColor: AppColors.skyLight,
                      ),
                    ),
                    Icon(Icons.auto_awesome,
                        color: AppColors.primary, size: 26),
                  ],
                ),
              ),
              SizedBox(height: 20),
              Text(
                'AI sedang menyusun itinerary',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 6),
              Text(
                'Jadwal harian dan perkiraan biaya sedang dibuat. '
                'Ini bisa memakan waktu sampai 1 menit.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
