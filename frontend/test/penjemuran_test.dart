import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:huller_abang/features/penjemuran/penjemuran_model.dart';
import 'package:huller_abang/features/penjemuran/penjemuran_page.dart';
import 'package:huller_abang/features/penjemuran/penjemuran_service.dart';

class _LayananJemur extends PenjemuranService {
  _LayananJemur(this.items);

  final List<Penjemuran> items;

  @override
  Future<List<Penjemuran>> ambilSemua({
    String? status,
    int? pelangganId,
    DateTime? tanggalDari,
    DateTime? tanggalSampai,
  }) async => items;
}

String _tgl(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

Penjemuran _item({
  int id = 1,
  String status = 'dijemur',
  int? durasi,
  bool? boleh,
  String? palingCepat,
  String mulai = '2026-10-26',
}) => Penjemuran.fromJson({
  'id': id,
  'pelanggan': 'Pak Budi',
  'kelas': 'Premium',
  'tanggal_masuk': '2026-10-20',
  'berat_basah': 200,
  'tanggal_mulai': mulai,
  'status': status,
  'durasi_hari': durasi,
  'boleh_diselesaikan': boleh,
  'tanggal_paling_cepat_selesai': palingCepat,
});

Future<void> _render(WidgetTester tester, Penjemuran item) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(home: PenjemuranPage(service: _LayananJemur([item]))),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Penjemuran: kontrak minimal 2 hari', () {
    test('memakai keputusan server dan tanggal paling cepat', () {
      final p = _item(durasi: 5, boleh: false, palingCepat: '2026-10-28');

      expect(p.bolehDiselesaikan, isFalse);
      expect(p.tanggalPalingCepatSelesai, DateTime(2026, 10, 28));
    });

    test(
      'menghitung cadangan dari tanggal mulai bila server belum mengirim',
      () {
        final hariIni = DateTime.now();
        final p = _item(mulai: _tgl(hariIni));

        expect(p.bolehDiselesaikan, isFalse);
        expect(
          p.tanggalPalingCepatSelesai,
          DateTime(hariIni.year, hariIni.month, hariIni.day + minHariJemur),
        );
      },
    );

    testWidgets('kurang dari 2 hari: tombol nonaktif dan alasannya tampil', (
      tester,
    ) async {
      await _render(
        tester,
        _item(durasi: 1, boleh: false, palingCepat: '2026-10-28'),
      );

      final tombol = tester.widget<FilledButton>(
        find.byKey(const Key('btn-selesaikan-1')),
      );
      expect(tombol.onPressed, isNull);
      expect(
        find.byKey(const Key('info-belum-bisa-selesai-1')),
        findsOneWidget,
      );
      expect(find.textContaining('minimal 2 hari'), findsOneWidget);
      expect(find.textContaining('28 Okt 2026'), findsOneWidget);
    });

    testWidgets('sudah cukup lama: tombol aktif tanpa peringatan', (
      tester,
    ) async {
      await _render(tester, _item(durasi: 2, boleh: true));

      final tombol = tester.widget<FilledButton>(
        find.byKey(const Key('btn-selesaikan-1')),
      );
      expect(tombol.onPressed, isNotNull);
      expect(find.byKey(const Key('info-belum-bisa-selesai-1')), findsNothing);
    });
  });
}
