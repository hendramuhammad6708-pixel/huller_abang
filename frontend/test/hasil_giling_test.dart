import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:huller_abang/core/api_client.dart';
import 'package:huller_abang/core/app_theme.dart';
import 'package:huller_abang/core/sesi.dart';
import 'package:huller_abang/features/penggilingan/hasil_giling.dart';
import 'package:huller_abang/features/penggilingan/models/padi_masuk.dart';
import 'package:huller_abang/features/penggilingan/padi_masuk_controller.dart';
import 'package:huller_abang/features/penggilingan/pages/form_hasil_giling_page.dart';
import 'package:huller_abang/features/penggilingan/widgets/kartu_kalkulasi_giling.dart';
import 'package:huller_abang/features/penggilingan/widgets/padi_masuk_card.dart';
import 'package:huller_abang/features/pengaturan/pengaturan_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object isi, [int status = 200]) => http.Response(
  jsonEncode(isi),
  status,
  headers: {'content-type': 'application/json'},
);

PadiMasuk _padi({String status = 'siap_giling', double? kering = 1000}) =>
    PadiMasuk(
      id: 7,
      nomorTransaksi: 'PM-20261027-0007',
      tanggal: DateTime(2026, 10, 27),
      pelangganId: 1,
      pelangganNama: 'Pak Warsito',
      kelasId: 1,
      kelasNama: 'Premium',
      beratKg: 1250,
      status: status,
      beratKeringKg: kering,
      persenSusut: 20,
    );

void main() {
  group('KalkulasiGiling', () {
    test('rumus sama dengan backend (5% upah, 30% hak operator)', () {
      final k = KalkulasiGiling.hitung(
        berasBersihKg: 650,
        beratKeringKg: 1000,
        persenUpah: 5,
        persenOperator: 30,
      );
      expect(k.bagi.upahKg, 32.5);
      expect(k.bagi.operatorKg, 9.75);
      expect(k.bagi.hullerKg, 22.75);
      expect(k.bagi.saldoPelangganKg, 617.5);
      expect(k.rendemenPersen, 65);
      expect(k.rendemenTidakWajar, isFalse);
    });

    test('rendemen dibulatkan 2 desimal seperti server', () {
      final k = KalkulasiGiling.hitung(
        berasBersihKg: 200,
        beratKeringKg: 300,
        persenUpah: 5,
        persenOperator: 5,
      );
      expect(k.rendemenPersen, 66.67);
    });

    test('tanpa berat kering rendemen null dan tidak ditandai', () {
      final k = KalkulasiGiling.hitung(
        berasBersihKg: 100,
        beratKeringKg: null,
        persenUpah: 5,
        persenOperator: 5,
      );
      expect(k.rendemenPersen, isNull);
      expect(k.rendemenTidakWajar, isFalse);
    });

    test('rendemen di luar 50–75% ditandai tidak wajar', () {
      KalkulasiGiling k(double beras) => KalkulasiGiling.hitung(
        berasBersihKg: beras,
        beratKeringKg: 1000,
        persenUpah: 5,
        persenOperator: 5,
      );
      expect(k(300).rendemenTidakWajar, isTrue);
      expect(k(900).rendemenTidakWajar, isTrue);
      expect(k(600).rendemenTidakWajar, isFalse);
    });
  });

  group('HasilGilingValidator', () {
    test('berat beras bersih wajib, angka, > 0', () {
      expect(HasilGilingValidator.beratBeras(''), isNotNull);
      expect(HasilGilingValidator.beratBeras('abc'), isNotNull);
      expect(HasilGilingValidator.beratBeras('0'), isNotNull);
      expect(HasilGilingValidator.beratBeras('650,5'), isNull);
      expect(HasilGilingValidator.beratBeras('650.5'), isNull);
    });

    test('tidak boleh melebihi berat kering', () {
      expect(
        HasilGilingValidator.beratBeras('1001', beratKeringKg: 1000),
        'Tidak boleh melebihi berat kering padi',
      );
      expect(
        HasilGilingValidator.beratBeras('1000', beratKeringKg: 1000),
        isNull,
      );
    });

    test('tanggal antara tanggal masuk dan hari ini', () {
      final masuk = DateTime(2026, 10, 20);
      final sekarang = DateTime(2026, 10, 27, 9);
      String? cek(DateTime d) => HasilGilingValidator.tanggal(
        d,
        tanggalMasuk: masuk,
        sekarang: sekarang,
      );
      expect(cek(DateTime(2026, 10, 27)), isNull);
      expect(cek(DateTime(2026, 10, 20)), isNull);
      expect(cek(DateTime(2026, 10, 28)), contains('masa depan'));
      expect(cek(DateTime(2026, 10, 19)), contains('sebelum tanggal padi'));
    });
  });

  group('PadiMasukController.simpanHasilGiling', () {
    final api = Sesi.instance.api;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      api.token = null;
    });

    test('mengirim payload sesuai kontrak lalu memuat ulang riwayat', () async {
      Map<String, dynamic>? body;
      String? path;
      api.klien = MockClient((req) async {
        if (req.method == 'POST') {
          path = req.url.path;
          body = jsonDecode(req.body) as Map<String, dynamic>;
          return _json({'success': true, 'message': 'ok', 'data': {}}, 201);
        }
        return _json({
          'success': true,
          'message': 'ok',
          'data': {
            'items': [],
            'meta': {'total': 0, 'page': 1, 'limit': 100},
          },
        });
      });

      await PadiMasukController().simpanHasilGiling(
        7,
        tanggal: DateTime(2026, 10, 27),
        berasBersihKg: 650.5,
        catatan: '  ',
      );

      expect(path, '/api/padi-masuk/7/hasil-giling');
      expect(body, {
        'tanggal': '2026-10-27',
        'berat_beras_bersih_kg': 650.5,
        'catatan': null,
      });
    });

    test('melempar galat validasi 422 dari server', () async {
      api.klien = MockClient(
        (_) async => _json({
          'success': false,
          'message': 'Data tidak valid',
          'errors': [
            {
              'field': 'padi_masuk',
              'message': 'Hasil giling untuk transaksi ini sudah tercatat.',
            },
          ],
        }, 422),
      );

      await expectLater(
        PadiMasukController().simpanHasilGiling(
          7,
          tanggal: DateTime(2026, 10, 27),
          berasBersihKg: 650,
        ),
        throwsA(
          isA<ApiJawaban>().having(
            (e) => e.errors['padi_masuk'],
            'errors[padi_masuk]',
            'Hasil giling untuk transaksi ini sudah tercatat.',
          ),
        ),
      );
    });
  });

  group('tampilan hasil giling (HP 360 px)', () {
    Future<void> render(WidgetTester tester, Widget halaman) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: halaman),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('kartu kosong sebelum berat diisi', (tester) async {
      await render(
        tester,
        const Scaffold(body: KartuKalkulasiGiling(kalkulasi: null)),
      );
      expect(find.textContaining('Isi berat beras bersih'), findsOneWidget);
    });

    testWidgets('kalkulasi diperbarui saat berat diketik', (tester) async {
      await render(
        tester,
        FormHasilGilingPage(
          padi: _padi(),
          controller: PadiMasukController(),
          pengaturan: PengaturanController(),
        ),
      );
      expect(find.byKey(const Key('info-berat-kering')), findsOneWidget);
      expect(find.byKey(const Key('kalk-saldo')), findsNothing);

      // Persentase bawaan controller saat API gagal: 5% upah, 5% operator
      await tester.enterText(
        find.byKey(const Key('field-beras-bersih')),
        '650',
      );
      await tester.pump();

      final saldo = find.byKey(const Key('kalk-saldo'), skipOffstage: false);
      await tester.ensureVisible(saldo);
      expect(tester.widget<Text>(saldo).data, '617,50 kg');
      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('kalk-rendemen'), skipOffstage: false),
            )
            .data,
        '65,00%',
      );
      expect(
        find.byKey(const Key('kalk-peringatan'), skipOffstage: false),
        findsNothing,
      );
    });

    testWidgets('rendemen tidak wajar memunculkan peringatan', (tester) async {
      await render(
        tester,
        FormHasilGilingPage(
          padi: _padi(),
          controller: PadiMasukController(),
          pengaturan: PengaturanController(),
        ),
      );
      await tester.enterText(
        find.byKey(const Key('field-beras-bersih')),
        '300',
      );
      await tester.pump();
      expect(
        find.byKey(const Key('kalk-peringatan'), skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('simpan menolak berat melebihi berat kering', (tester) async {
      await render(
        tester,
        FormHasilGilingPage(
          padi: _padi(),
          controller: PadiMasukController(),
          pengaturan: PengaturanController(),
        ),
      );
      await tester.enterText(
        find.byKey(const Key('field-beras-bersih')),
        '1200',
      );
      await tester.tap(find.byKey(const Key('btn-simpan-giling')));
      await tester.pump();
      expect(
        find.text(
          'Tidak boleh melebihi berat kering padi',
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      // Tidak ada dialog konfirmasi saat isian tidak valid
      expect(find.byKey(const Key('btn-konfirmasi-giling')), findsNothing);
    });

    testWidgets('tombol Input Hasil Giling hanya untuk Siap Giling', (
      tester,
    ) async {
      Widget kartu(String status) => PadiMasukCard(
        padi: _padi(status: status),
        onCetak: () {},
        onBagikan: () {},
        onVoid: () {},
        onHasilGiling: () {},
      );
      await render(
        tester,
        Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [kartu('siap_giling'), kartu('dijemur')],
          ),
        ),
      );
      expect(find.byKey(const Key('btn-hasil-giling-7')), findsOneWidget);
    });
  });
}
