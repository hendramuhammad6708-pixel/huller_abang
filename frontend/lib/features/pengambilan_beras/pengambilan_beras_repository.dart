import '../../core/api_client.dart';
import '../../core/sesi.dart';
import 'pengambilan_beras_model.dart';


abstract class PengambilanBerasRepository {
  Future<List<PelangganSaldo>> belumMengambil();

  Future<HasilPengambilan> catat({
    required int pelangganId,
    required JenisPengambilan jenis,
    required double jumlahKg,
    required DateTime tanggal,
  });
}

const bool pakaiDataTiruan =
bool.fromEnvironment('DATA_TIRUAN', defaultValue: true);

PengambilanBerasRepository buatRepository() =>
    pakaiDataTiruan ? PengambilanBerasTiruan() : PengambilanBerasApi();


class PengambilanBerasApi implements PengambilanBerasRepository {
  final ApiClient _api;
  PengambilanBerasApi([ApiClient? api]) : _api = api ?? Sesi.instance.api;

  @override
  Future<List<PelangganSaldo>> belumMengambil() async {
    final jwb = await _api.get('/pelanggan?limit=100');
    if (!jwb.sukses) throw PengambilanGagal(jwb.status, jwb.pesan);

    final data = jwb.data;
    final daftar =
    data is Map ? (data['items'] as List<dynamic>? ?? []) : <dynamic>[];
    return daftar
        .whereType<Map<String, dynamic>>()
        .map(PelangganSaldo.dariApi)
        .where((p) => p.saldoKg > 0)
        .toList()
      ..sort((a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()));
  }

  @override
  Future<HasilPengambilan> catat({
    required int pelangganId,
    required JenisPengambilan jenis,
    required double jumlahKg,
    required DateTime tanggal,
  }) async {
    final jwb = await _api.post('/pengambilan-beras', {
      'pelanggan_id': pelangganId,
      'jenis': jenis.nilaiApi,
      'jumlah_kg': jumlahKg,
      'tanggal': tanggalApi(tanggal),
    });
    if (!jwb.sukses) throw PengambilanGagal(jwb.status, jwb.pesan, jwb.errors);

    final d = jwb.data is Map ? jwb.data as Map<String, dynamic> : const {};
    return HasilPengambilan(
      diambilKg: d.containsKey('jumlah_kg') ? angkaDari(d['jumlah_kg']) : jumlahKg,
      sisaSaldoKg: angkaDari(d['sisa_saldo_kg'] ?? d['saldo_kg']),
    );
  }
}


class PengambilanBerasTiruan implements PengambilanBerasRepository {
  final Duration jeda;
  final List<PelangganSaldo> _data;

  PengambilanBerasTiruan({
    List<PelangganSaldo>? data,
    this.jeda = const Duration(milliseconds: 400),
  }) : _data = List.of(data ?? _contoh()); // salinan agar bisa diubah

  static List<PelangganSaldo> _contoh() => const [
    PelangganSaldo(
        id: 1, nama: 'Pak Warsito', saldoKg: 783.75, kontak: '081234567890'),
    PelangganSaldo(id: 2, nama: 'Bu Siti', saldoKg: 412.5),
    PelangganSaldo(
        id: 3,
        nama: 'Pak Anwar',
        saldoKg: 1250,
        tipe: 'pengepul',
        kontak: '082233445566'),
    PelangganSaldo(id: 4, nama: 'Bu Rina', saldoKg: 96.25),
    PelangganSaldo(id: 5, nama: 'Pak Dedi', saldoKg: 630),
  ];

  @override
  Future<List<PelangganSaldo>> belumMengambil() async {
    await Future.delayed(jeda);
    return _data.where((p) => p.saldoKg > 0).toList();
  }

  @override
  Future<HasilPengambilan> catat({
    required int pelangganId,
    required JenisPengambilan jenis,
    required double jumlahKg,
    required DateTime tanggal,
  }) async {
    await Future.delayed(jeda);
    final i = _data.indexWhere((p) => p.id == pelangganId);
    if (i < 0) throw const PengambilanGagal(404, 'Pelanggan tidak ditemukan.');
    if (jumlahKg <= 0) {
      throw const PengambilanGagal(422, 'Jumlah harus lebih dari 0.',
          {'jumlah_kg': 'Jumlah harus lebih dari 0.'});
    }
    final saldo = _data[i].saldoKg;
    if (jumlahKg > saldo + 0.0001) {
      throw const PengambilanGagal(
          422,
          'Jumlah melebihi saldo beras pelanggan.',
          {'jumlah_kg': 'Jumlah melebihi saldo beras pelanggan.'});
    }
    final baru = _data[i].dikurangi(jumlahKg);
    _data[i] = baru.saldoKg < 0.0001 ? baru.dikurangi(baru.saldoKg) : baru;
    return HasilPengambilan(diambilKg: jumlahKg, sisaSaldoKg: _data[i].saldoKg);
  }
}