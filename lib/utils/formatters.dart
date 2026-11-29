import 'package:flutter/material.dart';

const _monthsShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

const _monthsLong = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

// DateTime.weekday: 1 = Senin ... 7 = Minggu.
const _weekdaysShort = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _weekdaysLong = [
  'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
];

/// "Rp 5.000.000"
String formatRupiah(int value) {
  final negative = value < 0;
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final fromEnd = digits.length - i;
    buffer.write(digits[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buffer.write('.');
  }
  return '${negative ? '-' : ''}Rp $buffer';
}

/// Membuang jam/menit dari tanggal.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Jumlah hari dari [start] sampai [end], keduanya dihitung (11 -> 19 = 9).
int daysBetweenInclusive(DateTime start, DateTime end) {
  final a = DateTime.utc(start.year, start.month, start.day);
  final b = DateTime.utc(end.year, end.month, end.day);
  return b.difference(a).inDays + 1;
}

String weekdayShort(DateTime d) => _weekdaysShort[d.weekday - 1];
String monthShort(DateTime d) => _monthsShort[d.month - 1];

/// "11 Nov"
String dayMonthShort(DateTime d) => '${d.day} ${monthShort(d)}';

/// "11 Nov 2026"
String dateShort(DateTime d) => '${d.day} ${monthShort(d)} ${d.year}';

/// "RAB, 11 NOV"
String dayLabelUpper(DateTime d) =>
    '${weekdayShort(d)}, ${d.day} ${monthShort(d)}'.toUpperCase();

/// "Rabu, 11 November 2026"
String dateLong(DateTime d) =>
    '${_weekdaysLong[d.weekday - 1]}, ${d.day} ${_monthsLong[d.month - 1]} ${d.year}';

/// "14:00"
String formatTime(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

int timeToMinutes(TimeOfDay t) => t.hour * 60 + t.minute;
