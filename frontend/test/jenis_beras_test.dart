import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:huller_abang/core/app_theme.dart';
import 'package:huller_abang/core/sesi.dart';
import 'package:huller_abang/features/pengaturan/pengaturan_controller.dart';
import 'package:huller_abang/features/pengaturan/pengaturan_page.dart';

void main() {
  testWidgets('jenis beras bisa ditambahkan ke kelas', (tester) async {
    Map<String, dynamic>? terkirim;
    Sesi.instance.api.klien = MockClient((req) async {
      if (req.method == 'PUT') {
        terkirim = jsonDecode(req.body) as Map<String, dynamic>;
      }
      final data = req.url.path.endsWith('/kelas-padi')
          ? {
              'items': [
                {
                  'id': 1,
                  'nama_kelas': 'Kelas 1',
                  'jenis_beras': ['Sokan'],
                },
              ],
            }
          : <String, dynamic>{};
      return http.Response(
        jsonEncode({'success': true, 'message': 'ok', 'data': data}),
        200,
      );
    });

    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = PengaturanController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: PengaturanPage(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    final ubah = find.byTooltip('Ubah Kelas 1');
    await tester.ensureVisible(ubah);
    await tester.pumpAndSettle();
    await tester.tap(ubah);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('field-jenis')), 'IR 42');
    await tester.tap(find.byKey(const Key('btn-tambah-jenis')));
    await tester.pump();
    // Diketik tanpa menekan "+" tetap ikut tersimpan
    await tester.enterText(find.byKey(const Key('field-jenis')), 'Cisokan');
    await tester.tap(find.byKey(const Key('btn-simpan-kelas')));
    await tester.pumpAndSettle();

    expect(terkirim, {
      'nama_kelas': 'Kelas 1',
      'jenis_beras': ['Sokan', 'IR 42', 'Cisokan'],
    });
  });
}
