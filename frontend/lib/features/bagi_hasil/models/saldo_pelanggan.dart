import '../../penggilingan/models/padi_masuk.dart';

/// Saldo hanya boleh ditampilkan bila API menyediakan field numerik eksplisit.
/// Berat padi masuk atau berat kering TIDAK dipakai sebagai saldo.
double? _saldoDariApi(Map<String, dynamic> j) {
  for (final kunci in const [
    'saldo_kg',
    'saldo_bersih_kg',
    'saldo_pelanggan_kg',
  ]) {
    final nilai = j[kunci];
    if (nilai == null) continue;
    final angka = nilai is num
        ? nilai.toDouble()
        : double.tryParse(nilai.toString());
    if (angka != null && angka.isFinite) return angka;
  }
  return null;
}

/// Bagian pelanggan dari satu transaksi giling. Jangan memakai `saldo_kg`
/// transaksi karena itu bisa berarti saldo agregat, bukan hasil transaksi.
double? _bagianPelangganDariApi(Map<String, dynamic> j) {
  final langsung = j['bagian_pelanggan_kg'];
  if (langsung is num) return langsung.toDouble();
  final hasil = j['hasil_giling'];
  if (hasil is Map) {
    final nilai = hasil['bagian_pelanggan_kg'];
    if (nilai is num) return nilai.toDouble();
  }
  return null;
}

String? _teks(Map<String, dynamic> j, String kunci) {
  final nilai = j[kunci];
  if (nilai == null) return null;
  final teks = nilai.toString().trim();
  return teks.isEmpty ? null : teks;
}

/// Identitas pelanggan dari `GET /api/pelanggan` atau `data.pelanggan`
/// pada endpoint riwayat transaksi.
class PelangganRingkas {
  final int id;
  final String nama;
  final String? kontak;
  final String? tipe;
  final double? saldoKg;
  final String? statusTerakhir;

  const PelangganRingkas({
    required this.id,
    required this.nama,
    this.kontak,
    this.tipe,
    this.saldoKg,
    this.statusTerakhir,
  });

  factory PelangganRingkas.dariApi(Map<String, dynamic> j) {
    final id = j['id'];
    final nama = _teks(j, 'nama');
    if (id is! int || nama == null) {
      throw const FormatException('Data pelanggan dari API tidak lengkap');
    }
    return PelangganRingkas(
      id: id,
      nama: nama,
      kontak: _teks(j, 'kontak'),
      tipe: _teks(j, 'tipe_pelanggan'),
      saldoKg: _saldoDariApi(j),
      statusTerakhir:
          _teks(j, 'status_terakhir_label') ?? _teks(j, 'status_terakhir'),
    );
  }
}

/// Satu baris riwayat transaksi pelanggan. Field bagi hasil hanya dibaca
/// jika benar-benar dikirim backend; tidak ada angka yang dihitung lokal.
class TransaksiPelanggan {
  final int id;
  final String? nomorTransaksi;
  final DateTime? tanggal;
  final String? kelasNama;
  final String status;
  final double? beratBersihKg;
  final double? saldoPelangganKg;

  const TransaksiPelanggan({
    required this.id,
    this.nomorTransaksi,
    this.tanggal,
    this.kelasNama,
    this.status = '',
    this.beratBersihKg,
    this.saldoPelangganKg,
  });

  factory TransaksiPelanggan.dariApi(Map<String, dynamic> j) {
    final id = j['id'];
    if (id is! int) {
      throw const FormatException('Data transaksi dari API tidak lengkap');
    }

    final kelas = j['kelas_padi'];
    final kelasNama =
        _teks(j, 'nama_kelas') ??
        (kelas is Map
            ? _teks(kelas.cast<String, dynamic>(), 'nama_kelas')
            : null);

    final tanggalTeks = _teks(j, 'tanggal');
    final berat = j['berat_bersih_kg'] ??
        (j['hasil_giling'] is Map
            ? (j['hasil_giling'] as Map)['berat_beras_bersih_kg']
            : null);
    final beratBersih = berat is num
        ? berat.toDouble()
        : double.tryParse(berat?.toString() ?? '');

    return TransaksiPelanggan(
      id: id,
      nomorTransaksi: _teks(j, 'nomor_transaksi'),
      tanggal: tanggalTeks == null ? null : DateTime.tryParse(tanggalTeks),
      kelasNama: kelasNama,
      status: _teks(j, 'status_label') ?? _teks(j, 'status') ?? '',
      beratBersihKg:
          beratBersih != null && beratBersih.isFinite && beratBersih > 0
          ? beratBersih
          : null,
      saldoPelangganKg: _bagianPelangganDariApi(j),
    );
  }

  String get tanggalTampilan =>
      tanggal == null ? 'Tanggal tidak tersedia' : formatTanggal(tanggal!);
}

/// Respons `GET /api/pelanggan/{id}/riwayat-transaksi`.
class RiwayatSaldoPelanggan {
  final PelangganRingkas pelanggan;
  final List<TransaksiPelanggan> items;
  final int total;

  const RiwayatSaldoPelanggan({
    required this.pelanggan,
    required this.items,
    required this.total,
  });

  factory RiwayatSaldoPelanggan.dariApi(Map<String, dynamic> j) {
    final pelanggan = j['pelanggan'];
    if (pelanggan is! Map<String, dynamic>) {
      throw const FormatException(
        'Identitas pelanggan tidak tersedia dari API',
      );
    }
    final items = (j['items'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(TransaksiPelanggan.dariApi)
        .toList();
    final meta = j['meta'];
    final total = meta is Map ? meta['total'] : null;

    return RiwayatSaldoPelanggan(
      pelanggan: PelangganRingkas.dariApi(pelanggan),
      items: items,
      total: total is num ? total.toInt() : items.length,
    );
  }

  /// True hanya jika API benar-benar mengirim saldo (bukan hasil hitungan lokal).
  bool get saldoTersedia => pelanggan.saldoKg != null;

  /// True jika ada transaksi yang menyertakan pembagian hasil nyata.
  bool get adaRincianBagiHasil => items.any((e) => e.saldoPelangganKg != null);
}
