import '../../../core/api_client.dart';
import '../../../core/sesi.dart';
import '../models/rincian_bagi_hasil.dart';
import '../models/saldo_pelanggan.dart';

/// Galat yang berasal dari pemanggilan API modul bagi hasil.
class GalatBagiHasil implements Exception {
  final String pesan;
  final int status;

  const GalatBagiHasil(this.pesan, {this.status = 0});

  @override
  String toString() => pesan;
}

/// Service bagi hasil: memakai [ApiClient] milik [Sesi], bukan klien HTTP baru.
class BagiHasilService {
  final ApiClient _api;

  BagiHasilService({ApiClient? api}) : _api = api ?? Sesi.instance.api;

  /// POST /api/bagi-hasil. Persentase yang tidak dikirim diambil backend
  /// dari pengaturan, sesuai kontrak API.
  Future<ApiJawaban> hitung({
    required double beratBersihKg,
    double? persenUpah,
    double? persenHakOperator,
  }) {
    final body = <String, dynamic>{
      'berat_bersih_kg': beratBersihKg,
      'persen_upah': ?persenUpah,
      'persen_hak_operator': ?persenHakOperator,
    };

    return _api.post('/bagi-hasil', body);
  }

  /// Versi terstruktur dari [hitung]; melempar [GalatBagiHasil] bila gagal
  /// atau bila format respons tidak sesuai kontrak.
  Future<RincianBagiHasil> hitungRincian({
    required double beratBersihKg,
    double? persenUpah,
    double? persenHakOperator,
  }) async {
    final jwb = await hitung(
      beratBersihKg: beratBersihKg,
      persenUpah: persenUpah,
      persenHakOperator: persenHakOperator,
    );
    return _baca(jwb, RincianBagiHasil.dariApi);
  }

  /// GET /api/pengaturan — persentase upah dan hak operator bawaan backend.
  Future<PengaturanBagiHasil> muatPengaturan() async {
    final jwb = await _api.get('/pengaturan');
    return _baca(jwb, PengaturanBagiHasil.dariApi);
  }

  /// GET /api/pelanggan?limit=100 — daftar identitas pelanggan.
  Future<List<PelangganRingkas>> muatPelanggan() async {
    final data = _data(await _api.get('/pelanggan?limit=100'));
    return _daftar(data['items'], PelangganRingkas.dariApi);
  }

  /// GET /api/pelanggan/{id}/riwayat-transaksi?limit=10.
  /// Endpoint ini hanya menyediakan riwayat; saldo agregat tetap bergantung
  /// pada field eksplisit dari API (lihat [RiwayatSaldoPelanggan.saldoTersedia]).
  Future<RiwayatSaldoPelanggan> muatRiwayat(
    int pelangganId, {
    int limit = 10,
  }) async {
    final jwb = await _api.get(
      '/pelanggan/$pelangganId/riwayat-transaksi?limit=$limit',
    );
    return _baca(jwb, RiwayatSaldoPelanggan.dariApi);
  }

  /// GET /api/kelas-padi — master kelas untuk melengkapi nama pada rendemen.
  Future<Map<int, String>> muatNamaKelas() async {
    final data = _data(await _api.get('/kelas-padi'));
    final hasil = <int, String>{};
    for (final item in _items(data['items'])) {
      final id = item['id'];
      final nama = item['nama_kelas'];
      if (id is num && nama is String && nama.isNotEmpty) {
        hasil[id.toInt()] = nama;
      }
    }
    return hasil;
  }

  /// GET /api/padi-masuk?status=selesai_giling&limit=100.
  /// Items dikembalikan mentah agar model rendemen bisa menolak transaksi
  /// yang tidak memiliki `berat_bersih_kg` aktual.
  Future<List<Map<String, dynamic>>> muatTransaksiGiling() async {
    final data = _data(
      await _api.get('/padi-masuk?status=selesai_giling&limit=100'),
    );
    return _daftar(data['items'], (j) => j);
  }

  Map<String, dynamic> _data(ApiJawaban jwb) {
    if (!jwb.sukses) {
      final detail = jwb.errors.values.isNotEmpty
          ? jwb.errors.values.join(', ')
          : jwb.pesan;
      throw GalatBagiHasil(detail, status: jwb.status);
    }
    final data = jwb.data;
    if (data is! Map) {
      throw const GalatBagiHasil('Respons API tidak berbentuk objek');
    }
    return data.cast<String, dynamic>();
  }

  List<Map<String, dynamic>> _items(dynamic nilai) =>
      nilai is List ? nilai.whereType<Map<String, dynamic>>().toList() : [];

  List<T> _daftar<T>(dynamic nilai, T Function(Map<String, dynamic>) parse) {
    try {
      return _items(nilai).map(parse).toList();
    } on FormatException catch (e) {
      throw GalatBagiHasil('Format data API tidak dikenal: ${e.message}');
    }
  }

  T _baca<T>(ApiJawaban jwb, T Function(Map<String, dynamic>) parse) {
    final data = _data(jwb);
    try {
      return parse(data);
    } on FormatException catch (e) {
      throw GalatBagiHasil(
        'Format respons API tidak dikenal: ${e.message}',
        status: jwb.status,
      );
    }
  }
}
