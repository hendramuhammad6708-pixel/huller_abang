import 'package:flutter/material.dart' show DateTimeRange;

import '../../core/api_client.dart';
import '../../core/sesi.dart';
import '../penggilingan/models/padi_masuk.dart' show tanggalApi;
import 'models/stok_upah.dart';

/// Panggilan API stok upah (kontrak: docs/api/stok-upah.md).
class StokUpahApi {
  final ApiClient _api;

  StokUpahApi({ApiClient? api}) : _api = api ?? Sesi.instance.api;

  Future<ApiJawaban> saldo() => _api.get('/dashboard/summary');

  Future<ApiJawaban> mutasi({
    JenisStok? stok,
    String? jenis,
    DateTimeRange? rentang,
    int halaman = 1,
    int limit = 50,
  }) {
    final q = <String>[
      'limit=$limit',
      'page=$halaman',
      if (stok != null) 'kunci=${stok.kunci}',
      if (jenis != null) 'jenis=$jenis',
      if (rentang != null) 'dari=${tanggalApi(rentang.start)}',
      if (rentang != null) 'sampai=${tanggalApi(rentang.end)}',
    ];
    return _api.get('/stok-upah/mutasi?${q.join('&')}');
  }

  /// [saldoSistemKg] adalah saldo yang dilihat pengguna saat menghitung, agar
  /// server bisa menolak (409) bila stok sudah berubah di antaranya.
  Future<ApiJawaban> simpanOpname({
    required JenisStok stok,
    required double saldoSistemKg,
    required double stokFisikKg,
    String keterangan = '',
  }) => _api.post('/stok-upah/opname', {
    'kunci': stok.kunci,
    'saldo_sistem_kg': saldoSistemKg,
    'stok_fisik_kg': stokFisikKg,
    'keterangan': keterangan.trim().isEmpty ? null : keterangan.trim(),
  });
}
