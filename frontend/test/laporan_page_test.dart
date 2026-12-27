import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:huller_abang/core/sesi.dart';
import 'package:huller_abang/features/laporan/laporan_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object data) => http.Response(
      jsonEncode({'success': true, 'message': 'ok', 'data': data}),
      200,
      headers: {'content-type': 'application/json'},
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Sesi.instance.api.token = null;
  });

  testWidgets('halaman laporan menampilkan tombol unduh PDF/Excel dan 7 jenis laporan', (p) async {
    final dipanggil = <String>[];
    Sesi.instance.api.klien = MockClient((req) async {
      dipanggil.add(req.url.path);
      if (req.url.path.endsWith('/keuangan')) {
        return _json({
          'items': [
            {'label': '12 Des 2026', 'masuk': 800000, 'keluar': 0, 'saldo': 800000},
          ],
          'satuan': 'Rp',
          'ringkasan': {'total_pendapatan_rp': 800000},
          'meta': {'total': 1},
        });
      }
      return _json({
        'items': [
          {'label': 'Hari ini', 'masuk': 100, 'keluar': 40, 'saldo': 60},
        ],
        'satuan': 'kg',
        'ringkasan': {'total_masuk_kg': 100},
        'meta': {'total': 1},
      });
    });

    await p.pumpWidget(const MaterialApp(home: LaporanPage()));
    await p.pumpAndSettle();

    expect(find.text('Unduh PDF'), findsOneWidget);
    expect(find.text('Unduh Excel'), findsOneWidget);
    for (final jenis in [
      'Harian', 'Bulanan', 'Per Pelanggan', 'Saldo Beras',
      'Produksi', 'Hak Operator', 'Keuangan',
    ]) {
      expect(find.text(jenis), findsOneWidget);
    }
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('100 kg'), findsWidgets);
    expect(dipanggil, contains('/api/laporan/harian'));

    await p.tap(find.text('Unduh PDF'));
    await p.pumpAndSettle();
    expect(find.text('Unduh berkas hanya tersedia di browser'), findsOneWidget);

    await p.tap(find.text('Keuangan'));
    await p.pumpAndSettle();
    expect(dipanggil, contains('/api/laporan/keuangan'));
    expect(find.text('Rp 800000'), findsWidgets);
  });
}
