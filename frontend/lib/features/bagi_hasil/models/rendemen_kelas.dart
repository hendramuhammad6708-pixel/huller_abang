/// Satu baris rendemen per kelas padi.
///
/// Rumus: (berat beras bersih / berat padi yang digiling) x 100%.
/// Sumber berat padi adalah `berat_basah_kg` dari transaksi padi masuk.
/// `berat_kering_kg` (hasil penjemuran) SENGAJA tidak dipakai sebagai
/// beras bersih karena keduanya bukan ukuran yang sama.
class RendemenKelas {
  final int kelasId;
  final String namaKelas;
  final double beratPadiKg;
  final double berasBersihKg;
  final int jumlahTransaksi;

  const RendemenKelas({
    required this.kelasId,
    required this.namaKelas,
    required this.beratPadiKg,
    required this.berasBersihKg,
    required this.jumlahTransaksi,
  });

  double? get rendemenPersen {
    if (beratPadiKg <= 0 || berasBersihKg <= 0) return null;
    final hasil = berasBersihKg / beratPadiKg * 100;
    if (!hasil.isFinite || hasil > 100) return null;
    return hasil;
  }
}

/// Kumpulan rendemen yang dihitung hanya dari transaksi yang benar-benar
/// memiliki `berat_bersih_kg` dari API.
class DataRendemen {
  final List<RendemenKelas> items;
  final int jumlahTransaksiDibaca;
  final int jumlahTransaksiDenganBerasBersih;
  final int jumlahDataTidakValid;

  const DataRendemen({
    required this.items,
    required this.jumlahTransaksiDibaca,
    required this.jumlahTransaksiDenganBerasBersih,
    required this.jumlahDataTidakValid,
  });

  double get totalPadiKg =>
      items.fold(0.0, (jumlah, e) => jumlah + e.beratPadiKg);

  double get totalBerasBersihKg =>
      items.fold(0.0, (jumlah, e) => jumlah + e.berasBersihKg);

  double? get rendemenRataRata {
    if (totalPadiKg <= 0) return null;
    return totalBerasBersihKg / totalPadiKg * 100;
  }

  /// [items] adalah `data.items` dari `GET /api/padi-masuk`.
  /// [namaKelas] berasal dari `GET /api/kelas-padi` untuk melengkapi nama
  /// ketika transaksi hanya mengirim `kelas_padi_id`.
  factory DataRendemen.dariApi({
    required List<dynamic> items,
    required Map<int, String> namaKelas,
  }) {
    final terkumpul = <int, _Akumulasi>{};
    var dibaca = 0;
    var bersih = 0;
    var tidakValid = 0;

    for (final entry in items) {
      if (entry is! Map<String, dynamic>) continue;
      dibaca++;

      final padi = _angka(entry['berat_basah_kg']);
      // Hanya field ini yang merupakan beras bersih. Jangan membaca
      // berat_kering_kg / penjemuran.berat_kering_kg.
      final beras = _angka(entry['berat_bersih_kg']);
      if (padi == null || beras == null) continue;
      if (padi <= 0 || beras <= 0 || beras > padi) {
        tidakValid++;
        continue;
      }
      bersih++;

      final kelas = entry['kelas_padi'];
      final kelasId = entry['kelas_padi_id'];
      final id = kelasId is num
          ? kelasId.toInt()
          : (kelas is Map && kelas['id'] is num
                ? (kelas['id'] as num).toInt()
                : 0);
      final nama =
          (entry['nama_kelas'] as String?) ??
          (kelas is Map ? kelas['nama_kelas'] as String? : null) ??
          namaKelas[id] ??
          'Kelas tidak diketahui';

      final akumulasi = terkumpul.putIfAbsent(
        id,
        () => _Akumulasi(kelasId: id, namaKelas: nama),
      );
      akumulasi.beratPadiKg += padi;
      akumulasi.berasBersihKg += beras;
      akumulasi.jumlahTransaksi++;
      if (akumulasi.namaKelas == 'Kelas tidak diketahui' &&
          namaKelas[id] != null) {
        akumulasi.namaKelas = namaKelas[id]!;
      }
    }

    final hasil =
        terkumpul.values
            .map(
              (e) => RendemenKelas(
                kelasId: e.kelasId,
                namaKelas: e.namaKelas,
                beratPadiKg: e.beratPadiKg,
                berasBersihKg: e.berasBersihKg,
                jumlahTransaksi: e.jumlahTransaksi,
              ),
            )
            .where((e) => e.rendemenPersen != null)
            .toList()
          ..sort((a, b) => a.namaKelas.compareTo(b.namaKelas));

    return DataRendemen(
      items: hasil,
      jumlahTransaksiDibaca: dibaca,
      jumlahTransaksiDenganBerasBersih: bersih,
      jumlahDataTidakValid: tidakValid,
    );
  }

  static double? _angka(dynamic nilai) {
    final hasil = nilai is num
        ? nilai.toDouble()
        : double.tryParse(nilai?.toString() ?? '');
    return hasil != null && hasil.isFinite ? hasil : null;
  }
}

class _Akumulasi {
  final int kelasId;
  String namaKelas;
  double beratPadiKg = 0;
  double berasBersihKg = 0;
  int jumlahTransaksi = 0;

  _Akumulasi({required this.kelasId, required this.namaKelas});
}
