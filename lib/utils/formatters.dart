import 'package:flutter/material.dart';

const _monthsShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

const _monthsLong = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

const _weekdaysShort = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _weekdaysLong = [
  'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
];

String formatNumber(int value) {
  final negative = value < 0;
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final fromEnd = digits.length - i;
    buffer.write(digits[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buffer.write('.');
  }
  return '${negative ? '-' : ''}$buffer';
}

String formatRupiah(int value) =>
    '${value < 0 ? '-' : ''}Rp ${formatNumber(value.abs())}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

int daysBetweenInclusive(DateTime start, DateTime end) {
  final a = DateTime.utc(start.year, start.month, start.day);
  final b = DateTime.utc(end.year, end.month, end.day);
  return b.difference(a).inDays + 1;
}

String weekdayShort(DateTime d) => _weekdaysShort[d.weekday - 1];
String monthShort(DateTime d) => _monthsShort[d.month - 1];

String dayMonthShort(DateTime d) => '${d.day} ${monthShort(d)}';

String dateShort(DateTime d) => '${d.day} ${monthShort(d)} ${d.year}';

String dayLabelUpper(DateTime d) =>
    '${weekdayShort(d)}, ${d.day} ${monthShort(d)}'.toUpperCase();

String dateLong(DateTime d) =>
    '${_weekdaysLong[d.weekday - 1]}, ${d.day} ${_monthsLong[d.month - 1]} ${d.year}';

String formatTime(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

int timeToMinutes(TimeOfDay t) => t.hour * 60 + t.minute;
