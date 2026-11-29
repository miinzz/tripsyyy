import 'package:flutter/material.dart';

import '../models/itinerary.dart';

const _k = 1000;

int _seq = 0;

Stop _stop(
  String name,
  int hour,
  int minute,
  StopCategory category,
  int cost, [
  String notes = '',
]) {
  _seq++;
  return Stop(
    id: 'sample-$_seq',
    name: name,
    time: TimeOfDay(hour: hour, minute: minute),
    category: category,
    cost: cost,
    notes: notes,
  );
}

ItineraryDay _day(
  int year,
  int month,
  int day,
  int temp,
  String condition,
  List<Stop> stops,
) {
  final date = DateTime(year, month, day);
  return ItineraryDay(
    id: Itinerary.dayIdFor(date),
    date: date,
    weather: Weather(temp, condition),
    stops: stops,
  );
}

const _t = StopCategory.transport;
const _l = StopCategory.lodging;
const _f = StopCategory.food;
const _a = StopCategory.activity;

/// Data contoh. Total Jawa Tengah = Rp 5.000.000
/// (Transport 1.200.000, Penginapan 1.800.000, Makan 1.200.000,
/// Aktivitas 800.000), hari pertama Rp 300.000 dengan 3 stop.
List<Itinerary> buildSampleItineraries() {
  _seq = 0;

  final jawaTengah = Itinerary(
    id: '6af30d1335afc4ce23d61358',
    destination: 'Indonesia, Jawa Tengah',
    startDate: DateTime(2026, 11, 11),
    endDate: DateTime(2026, 11, 19),
    travelers: 3,
    category: 'Liburan',
    budget: 5000 * _k,
    days: [
      _day(2026, 11, 11, 28, 'Cerah', [
        _stop('Check-in hotel di Semarang', 14, 0, _l, 225 * _k,
            'Hotel dekat Stasiun Tawang. Siapkan KTP semua peserta.'),
        _stop('Jalan-jalan Kota Lama', 16, 0, _a, 0,
            'Gratis. Foto di Gereja Blenduk dan Taman Srigunting.'),
        _stop('Makan malam Lumpia Gang Lombok', 19, 0, _f, 75 * _k),
      ]),
      _day(2026, 11, 12, 29, 'Berawan', [
        _stop('Lawang Sewu', 9, 0, _a, 100 * _k,
            'Datang pagi agar tidak terlalu ramai.'),
        _stop('Makan siang Soto Bangkong', 12, 30, _f, 100 * _k),
        _stop('Menginap di Semarang', 21, 0, _l, 225 * _k),
      ]),
      _day(2026, 11, 13, 26, 'Hujan ringan', [
        _stop('Sewa mobil Semarang → Dieng', 8, 0, _t, 350 * _k,
            'Sewa mobil + BBM, perjalanan sekitar 4 jam.'),
        _stop('Makan siang Mie Ongklok', 12, 30, _f, 150 * _k),
        _stop('Check-in homestay di Dieng', 16, 0, _l, 225 * _k),
      ]),
      _day(2026, 11, 14, 20, 'Berkabut', [
        _stop('Telaga Warna & Kawah Sikidang', 8, 0, _a, 150 * _k,
            'Bawa jaket tebal, udara dingin.'),
        _stop('Makan siang di Dieng', 12, 30, _f, 150 * _k),
        _stop('Menginap di Dieng', 20, 0, _l, 225 * _k),
      ]),
      _day(2026, 11, 15, 21, 'Berawan', [
        _stop('Sunrise di Bukit Sikunir', 4, 30, _a, 100 * _k,
            'Berangkat dari homestay sebelum subuh.'),
        _stop('Sarapan & kemas barang', 8, 0, _f, 100 * _k),
        _stop('Perjalanan Dieng → Magelang', 10, 0, _t, 250 * _k),
        _stop('Check-in hotel di Magelang', 15, 0, _l, 225 * _k),
      ]),
      _day(2026, 11, 16, 27, 'Cerah', [
        _stop('Candi Borobudur', 6, 0, _a, 200 * _k,
            'Datang pagi untuk menghindari panas dan antrean.'),
        _stop('Makan siang dekat Borobudur', 12, 30, _f, 150 * _k),
        _stop('Menginap di Magelang', 20, 0, _l, 225 * _k),
      ]),
      _day(2026, 11, 17, 28, 'Cerah', [
        _stop('Perjalanan Magelang → Solo', 8, 0, _t, 200 * _k),
        _stop('Keraton Surakarta', 11, 0, _a, 150 * _k),
        _stop('Makan siang nasi liwet', 13, 0, _f, 200 * _k),
        _stop('Check-in hotel di Solo', 15, 0, _l, 225 * _k),
      ]),
      _day(2026, 11, 18, 29, 'Berawan', [
        _stop('Belajar membatik di Laweyan', 9, 0, _a, 100 * _k),
        _stop('Makan malam perpisahan', 19, 0, _f, 275 * _k),
        _stop('Menginap di Solo', 21, 0, _l, 225 * _k),
      ]),
      _day(2026, 11, 19, 27, 'Cerah', [
        _stop('Pulang dari Solo', 9, 0, _t, 400 * _k,
            'Tiket pulang untuk 3 orang.'),
      ]),
    ],
  );

  final jawaTimur = Itinerary(
    id: '6ae75c2ea22077c5804dcadb',
    destination: 'Indonesia, Jawa Timur',
    startDate: DateTime(2026, 12, 5),
    endDate: DateTime(2026, 12, 9),
    travelers: 1,
    category: 'Petualangan',
    budget: 3000 * _k,
    days: [
      _day(2026, 12, 5, 30, 'Cerah', [
        _stop('Kereta Jombang → Surabaya', 7, 0, _t, 60 * _k),
        _stop('Tugu Pahlawan & Museum Sepuluh Nopember', 10, 0, _a, 15 * _k),
        _stop('Makan siang Rawon Setan', 12, 30, _f, 45 * _k),
        _stop('Check-in hotel di Surabaya', 15, 0, _l, 250 * _k),
        _stop('House of Sampoerna', 16, 30, _a, 0, 'Masuk gratis.'),
      ]),
      _day(2026, 12, 6, 29, 'Berawan', [
        _stop('Surabaya → Malang', 8, 0, _t, 80 * _k),
        _stop('Makan siang Bakso President', 12, 0, _f, 40 * _k),
        _stop('Kampung Warna-Warni Jodipan', 15, 0, _a, 10 * _k),
        _stop('Menginap di Malang', 20, 0, _l, 275 * _k),
      ]),
      _day(2026, 12, 7, 22, 'Berkabut', [
        _stop('Jeep sharing ke Bromo', 2, 30, _t, 250 * _k,
            'Jemputan dari penginapan.'),
        _stop('Sunrise di Penanjakan', 4, 30, _a, 35 * _k),
        _stop('Menginap di Malang', 21, 0, _l, 275 * _k),
      ]),
      _day(2026, 12, 8, 28, 'Cerah', [
        _stop('Museum Angkut', 10, 0, _a, 100 * _k),
        _stop('Makan malam di Alun-alun Batu', 19, 0, _f, 50 * _k),
        _stop('Menginap di Malang', 21, 0, _l, 275 * _k),
      ]),
      _day(2026, 12, 9, 29, 'Cerah', [
        _stop('Pulang Malang → Jombang', 9, 0, _t, 70 * _k),
      ]),
    ],
  );

  final bali = Itinerary(
    id: '6b0a1d3f9c2e4a5b8d7f6e01',
    destination: 'Indonesia, Bali',
    startDate: DateTime(2027, 1, 8),
    endDate: DateTime(2027, 1, 11),
    travelers: 5,
    category: 'Keluarga',
    budget: 12000 * _k,
    days: [
      _day(2027, 1, 8, 31, 'Cerah', [
        _stop('Check-in villa di Ubud', 14, 0, _l, 1200 * _k),
        _stop('Makan malam babi guling', 19, 0, _f, 450 * _k),
      ]),
      _day(2027, 1, 9, 30, 'Berawan', [
        _stop('Sewa mobil + sopir', 8, 0, _t, 700 * _k),
        _stop('Tegallalang Rice Terrace', 9, 0, _a, 250 * _k),
        _stop('Pura Tirta Empul', 13, 0, _a, 200 * _k),
        _stop('Menginap di Ubud', 20, 0, _l, 1200 * _k),
      ]),
      _day(2027, 1, 10, 29, 'Hujan ringan', [
        _stop('Sewa mobil + sopir', 8, 0, _t, 700 * _k),
        _stop('Tanah Lot saat sunset', 16, 0, _a, 300 * _k),
        _stop('Makan malam seafood Jimbaran', 19, 30, _f, 900 * _k),
        _stop('Menginap di Ubud', 21, 30, _l, 1200 * _k),
      ]),
      _day(2027, 1, 11, 31, 'Cerah', [
        _stop('Check-out & ke bandara', 10, 0, _t, 400 * _k),
      ]),
    ],
  );

  return [jawaTengah, jawaTimur, bali];
}
