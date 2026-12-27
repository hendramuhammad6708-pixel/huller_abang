import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:huller_abang/core/api_client.dart';
import 'package:huller_abang/core/app_theme.dart';
import 'package:huller_abang/features/stok_upah/models/stok_upah.dart';
import 'package:huller_abang/features/stok_upah/opname_validator.dart';
import 'package:huller_abang/features/stok_upah/pages/stok_upah_page.dart';
import 'package:huller_abang/features/stok_upah/stok_upah_api.dart';
import 'package:huller_abang/features/stok_upah/stok_upah_controller.dart';

http.Response _json(Object? data, [int status = 200]) => http.Response(
  jsonEncode({'success': status < 300, 'message': 'pesan', 'data': data}),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> _mutasi(int id, {String jenis = 'hasil_giling'}) => {
  'id': id,
  'kunci': 'upah_owner',
  'jenis': jenis,
  'jumlah_kg': jenis == 'opname' ? -5 : 22.75,
  'saldo_sebelum_kg': 100,
  'saldo_sesudah_kg': jenis == 'opname' ? 95 : 122.75,
  'keterangan': 'Keterangan mutasi yang cukup panjang untuk layar kecil $id',
  'nomor_transaksi': null,
  'dibuat_oleh': 'Pak Abang',
  'created_at': '2026-12-01T03:15:00.000000Z',
};

/// Server tiruan; semua permintaan ditampung di [log].
class _Server {
  final log = <http.Request>[];
  double owner = 122.75;
  int statusMutasi = 200;
  int statusOpname = 201;
  int total = 2;

  late final controller = StokUpahController(
    api: StokUpahApi(api: ApiClient(klien: MockClient(_jawab))),
  );

  Iterable<http.Request> ke(String path) =>
      log.where((r) => r.url.path.endsWith(path));

  Future<http.Response> _jawab(http.Request r) async {
    log.add(r);
    if (r.url.path.endsWith('/dashboard/summary')) {
      return _json({
        'stok_upah': {'upah_owner_kg': owner, 'hak_operator_kg': 10},
      });
    }
    if (r.url.path.endsWith('/opname')) return _json(null, statusOpname);
    if (statusMutasi != 200) return _json(null, statusMutasi);
    final page = int.parse(r.url.queryParameters['page']!);
    return _json({
      'items': [_mutasi(page * 10), _mutasi(page * 10 + 1, jenis: 'opname')],
      'meta': {'total': total},
    });
  }
}

void main() {
  test('perubahan bertanda dan jenis dibaca dari API', () {
    final m = MutasiStok.dariApi(_mutasi(1, jenis: 'opname'));
    expect(m.perubahanKg, -5);
    expect(m.stok, JenisStok.owner);
    expect(m.jenisLabel, 'Stok opname');
  });

  test('stok fisik: nol boleh, titik ribuan dan negatif ditolak', () {
    expect(OpnameValidator.stokFisik('0'), isNull);
    expect(OpnameValidator.stokFisik('1250,5'), isNull);
    expect(OpnameValidator.parseKg('1250,5'), 1250.5);
    for (final v in ['', '-1', '1.250', 'abc', 'NaN', '1e5']) {
      expect(OpnameValidator.stokFisik(v), isNotNull, reason: v);
    }
  });

  test('keterangan wajib hanya bila ada selisih', () {
    expect(OpnameValidator.keterangan(' ', adaSelisih: true), isNotNull);
    expect(OpnameValidator.keterangan('', adaSelisih: false), isNull);
    expect(OpnameValidator.keterangan('a' * 256, adaSelisih: true), isNotNull);
  });

  test('filter dikirim ke server dan muatLagi menambah halaman', () async {
    final s = _Server()..total = 4;
    final c = s.controller;
    await c.pilihStok(JenisStok.operator);
    await c.pilihOpname(true);
    await c.pilihRentang(
      DateTimeRange(start: DateTime(2026, 12), end: DateTime(2026, 12, 5)),
    );
    expect(s.log.last.url.queryParameters, {
      'limit': '50',
      'page': '1',
      'kunci': 'hak_operator',
      'jenis': 'opname',
      'dari': '2026-12-01',
      'sampai': '2026-12-05',
    });
    expect(c.adaLagi, isTrue);
    await c.muatLagi();
    expect(c.items.map((e) => e.id), [10, 11, 20, 21]);
    expect(c.adaLagi, isFalse);
  });

  Future<void> render(WidgetTester tester, _Server s) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: StokUpahPage(controller: s.controller),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> bukaOpname(WidgetTester tester, String fisik) async {
    await tester.tap(find.byKey(const Key('fab-opname')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('field-stok-fisik')), fisik);
    await tester.pump();
  }

  Future<void> isiKeterangan(WidgetTester tester) async {
    final f = find.byKey(const Key('field-keterangan'), skipOffstage: false);
    await tester.ensureVisible(f);
    await tester.enterText(f, 'Karung bocor');
  }

  String teks(WidgetTester tester, String kunci) =>
      tester.widget<Text>(find.byKey(Key(kunci), skipOffstage: false)).data!;

  testWidgets('menampilkan saldo dan mutasi di layar kecil', (tester) async {
    await render(tester, _Server());
    expect(teks(tester, 'saldo-total'), '132,75 kg');
    await tester.scrollUntilVisible(
      find.byKey(const Key('mutasi-11')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('−5 kg'), findsOneWidget);
  });

  testWidgets('404 dijelaskan sebagai belum tersedia, saldo tetap tampil', (
    tester,
  ) async {
    await render(tester, _Server()..statusMutasi = 404);
    expect(
      find.textContaining('belum tersedia di server', skipOffstage: false),
      findsOneWidget,
    );
    expect(teks(tester, 'saldo-total'), '132,75 kg');
  });

  testWidgets('opname: selisih otomatis, keterangan wajib, lalu tersimpan', (
    tester,
  ) async {
    final s = _Server();
    await render(tester, s);
    await bukaOpname(tester, '120');
    expect(teks(tester, 'opname-selisih'), '−2,75 kg');

    await tester.tap(find.byKey(const Key('btn-simpan-opname')));
    await tester.pumpAndSettle();
    expect(s.ke('/opname'), isEmpty);
    expect(
      find.text('Jelaskan penyebab selisih', skipOffstage: false),
      findsOneWidget,
    );

    await isiKeterangan(tester);
    await tester.tap(find.byKey(const Key('btn-simpan-opname')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn-konfirmasi-opname')));
    await tester.pumpAndSettle();

    expect(jsonDecode(s.ke('/opname').single.body), {
      'kunci': 'upah_owner',
      'saldo_sistem_kg': 122.75,
      'stok_fisik_kg': 120,
      'keterangan': 'Karung bocor',
    });
    // Kembali ke halaman stok dan data dimuat ulang
    expect(find.byKey(const Key('field-stok-fisik')), findsNothing);
    expect(s.ke('/dashboard/summary'), hasLength(2));
  });

  testWidgets('409: form tetap terbuka dengan saldo sistem terbaru', (
    tester,
  ) async {
    final s = _Server()..statusOpname = 409;
    await render(tester, s);
    await bukaOpname(tester, '120');
    await isiKeterangan(tester);
    s.owner = 150;
    await tester.tap(find.byKey(const Key('btn-simpan-opname')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn-konfirmasi-opname')));
    await tester.pumpAndSettle();

    expect(teks(tester, 'opname-sistem'), '150 kg');
    expect(teks(tester, 'opname-selisih'), '−30 kg');
  });
}
