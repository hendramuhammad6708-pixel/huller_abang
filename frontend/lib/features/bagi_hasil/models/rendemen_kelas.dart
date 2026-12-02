/// Satu baris rendemen per kelas padi.
///
/// Rumus: (berat beras bersih / berat kering padi) x 100%.
/// Penyebut memakai `berat_kering_kg`, sama dengan perhitungan backend
/// (`hasil_giling.rendemen_persen`) dan kartu kalkulasi di form giling.
class RendemenKelas {
  final int kelasId;
  final String namaKelas;
  final double beratKeringKg;
  final double berasBersihKg;
  final int jumlahTransaksi;

  const RendemenKelas({
    required this.kelasId,
    required this.namaKelas,
    required this.beratKeringKg,
    required this.berasBersihKg,
    required this.jumlahTransaksi,
  });

  double? get rendemenPersen {
    if (beratKeringKg <= 0 || berasBersihKg <= 0) return null;
    final hasil = berasBersihKg / beratKeringKg * 100;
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

  double get totalBeratKeringKg =>
      items.fold(0.0, (jumlah, e) => jumlah + e.beratKeringKg);

  double get totalBerasBersihKg =>
      items.fold(0.0, (jumlah, e) => jumlah + e.berasBersihKg);

  double? get rendemenRataRata {
    if (totalBeratKeringKg <= 0) return null;
    return totalBerasBersihKg / totalBeratKeringKg * 100;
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

      final kering = _angka(entry['berat_kering_kg']);
      final beras = _beratBersih(entry);
      if (kering == null || beras == null) continue;
      if (kering <= 0 || beras <= 0 || beras > kering) {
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
      akumulasi.beratKeringKg += kering;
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
                beratKeringKg: e.beratKeringKg,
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

  /// API baru mengirim `berat_bersih_kg` di level atas; bentuk lama
  /// menyimpannya di `hasil_giling.berat_beras_bersih_kg`.
  static double? _beratBersih(Map<String, dynamic> entry) {
    final langsung = _angka(entry['berat_bersih_kg']);
    if (langsung != null) return langsung;
    final hasil = entry['hasil_giling'];
    if (hasil is Map) {
      return _angka(hasil['berat_beras_bersih_kg']);
    }
    return null;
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
  double beratKeringKg = 0;
  double berasBersihKg = 0;
  int jumlahTransaksi = 0;

  _Akumulasi({required this.kelasId, required this.namaKelas});
}
