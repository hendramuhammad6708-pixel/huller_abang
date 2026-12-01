/// Model hasil perhitungan bagi hasil dari `POST /api/bagi-hasil`.
///
/// Kontrak backend (dokumentasi API): tiap langkah dibulatkan 2 desimal.
///   upah            = beras bersih x persen_upah / 100
///   operator        = upah x persen_hak_operator / 100
///   huller          = upah - operator
///   saldo pelanggan = beras bersih - upah
/// Perhitungan tidak dilakukan ulang di sini: angka diambil dari API agar
/// aturan bisnis backend tetap jadi sumber kebenaran.
class RincianBagiHasil {
  final double beratBersihKg;
  final double persenUpah;
  final double persenHakOperator;
  final double upahKg;
  final double operatorKg;
  final double hullerKg;
  final double saldoPelangganKg;

  const RincianBagiHasil({
    required this.beratBersihKg,
    required this.persenUpah,
    required this.persenHakOperator,
    required this.upahKg,
    required this.operatorKg,
    required this.hullerKg,
    required this.saldoPelangganKg,
  });

  factory RincianBagiHasil.dariApi(Map<String, dynamic> j) {
    double angka(String kunci) {
      final nilai = j[kunci];
      final hasil = nilai is num
          ? nilai.toDouble()
          : double.tryParse(nilai?.toString() ?? '');
      if (hasil == null || !hasil.isFinite) {
        throw FormatException('Field $kunci tidak valid dari API');
      }
      return hasil;
    }

    final berat = angka('berat_bersih_kg');
    final persenUpah = angka('persen_upah');
    final persenOperator = angka('persen_hak_operator');
    final upah = angka('upah_kg');
    final operator = angka('operator_kg');
    final huller = angka('huller_kg');
    final saldo = angka('saldo_pelanggan_kg');

    if (berat <= 0) {
      throw const FormatException('Berat beras bersih dari API tidak valid');
    }
    if (persenUpah < 0 ||
        persenUpah > 100 ||
        persenOperator < 0 ||
        persenOperator > 100) {
      throw const FormatException('Persentase dari API tidak valid');
    }
    if (upah < 0 || operator < 0 || huller < 0 || saldo < 0) {
      throw const FormatException('Komponen bagi hasil dari API tidak valid');
    }

    return RincianBagiHasil(
      beratBersihKg: berat,
      persenUpah: persenUpah,
      persenHakOperator: persenOperator,
      upahKg: upah,
      operatorKg: operator,
      hullerKg: huller,
      saldoPelangganKg: saldo,
    );
  }
}

/// Persentase bawaan dari `GET /api/pengaturan`.
///
/// Nilai null berarti backend belum mengisi kunci tersebut; halaman tidak boleh
/// menggantinya dengan angka fiktif.
class PengaturanBagiHasil {
  final double? persenUpah;
  final double? persenHakOperator;

  const PengaturanBagiHasil({this.persenUpah, this.persenHakOperator});

  factory PengaturanBagiHasil.dariApi(Map<String, dynamic> j) {
    double? persen(String kunci) {
      final nilai = j[kunci];
      final hasil = nilai is num
          ? nilai.toDouble()
          : double.tryParse(nilai?.toString() ?? '');
      if (hasil == null || !hasil.isFinite || hasil < 0 || hasil > 100) {
        return null;
      }
      return hasil;
    }

    return PengaturanBagiHasil(
      persenUpah: persen('persen_upah'),
      persenHakOperator: persen('persen_hak_operator'),
    );
  }
}
