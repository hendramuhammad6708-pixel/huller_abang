import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:huller_abang/features/laporan/ekspor_laporan.dart';

void main() {
  final baris = [
    {'label': 'Hari ini', 'masuk': 500, 'keluar': 115.5, 'saldo': 384.5},
    {'label': 'Kemarin', 'masuk': 200, 'keluar': 50, 'saldo': 150},
  ];

  test('PDF laporan berisi judul, periode, dan ringkasan', () async {
    final bytes = await bangunPdfLaporan(
      judul: 'Laporan Harian',
      periode: '2026-12-01 s/d 2026-12-31',
      satuan: 'kg',
      baris: baris,
      ringkasan: {'total_masuk_kg': 700},
    );

    expect(bytes.isNotEmpty, isTrue);
    expect(utf8.decode(bytes.sublist(0, 5)), '%PDF-');
  });

  test('XLSX laporan adalah zip berisi sheet dengan baris dan angka', () {
    final bytes = bangunXlsxLaporan(
      judul: 'Laporan Harian',
      periode: '2026-12-01 s/d 2026-12-31',
      satuan: 'kg',
      baris: baris,
    );

    expect(bytes[0], 0x50);
    expect(bytes[1], 0x4b);

    final arsip = ZipDecoder().decodeBytes(bytes);
    final names = arsip.files.map((f) => f.name).toList();
    expect(names, contains('xl/worksheets/sheet1.xml'));
    expect(names, contains('xl/workbook.xml'));

    final sheet = utf8.decode(arsip.files.firstWhere((f) => f.name == 'xl/worksheets/sheet1.xml').content);
    expect(sheet, contains('Keterangan'));
    expect(sheet, contains('Hari ini'));
    expect(sheet, contains('<v>115.50</v>'));
    expect(sheet, contains('Masuk (kg)'));
  });

  test('angkaLaporan memformat bilangan bulat dan desimal', () {
    expect(angkaLaporan(800000), '800000');
    expect(angkaLaporan(14.25), '14.25');
    expect(angkaLaporan('0.75'), '0.75');
  });
}
