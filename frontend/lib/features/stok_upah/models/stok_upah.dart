/// Dua kantong stok upah huller; [kunci] sama dengan `stok_upah_huller.kunci`.
enum JenisStok {
  owner('upah_owner', 'Bagian owner'),
  operator('hak_operator', 'Hak operator');

  final String kunci;
  final String label;
  const JenisStok(this.kunci, this.label);

  static JenisStok? dariKunci(String? kunci) =>
      values.where((j) => j.kunci == kunci).firstOrNull;
}

/// Saldo stok upah saat ini (`stok_upah` pada GET /api/dashboard/summary).
class SaldoStok {
  final double ownerKg;
  final double operatorKg;

  const SaldoStok({required this.ownerKg, required this.operatorKg});

  double get totalKg => bulat2(ownerKg + operatorKg);

  double untuk(JenisStok jenis) => switch (jenis) {
    JenisStok.owner => ownerKg,
    JenisStok.operator => operatorKg,
  };

  factory SaldoStok.dariApi(Map<String, dynamic> j) => SaldoStok(
    ownerKg: _angka(j['upah_owner_kg']),
    operatorKg: _angka(j['hak_operator_kg']),
  );
}

/// Satu baris mutasi stok upah (tabel `mutasi_stok_upah`).
class MutasiStok {
  static const jenisHasilGiling = 'hasil_giling';
  static const jenisOpname = 'opname';

  final int id;
  final JenisStok? stok;
  final String jenis;
  final double saldoSebelumKg;
  final double saldoSesudahKg;
  final String keterangan;
  final String nomorTransaksi;
  final String dibuatOleh;
  final DateTime waktu;

  const MutasiStok({
    required this.id,
    required this.stok,
    required this.jenis,
    required this.saldoSebelumKg,
    required this.saldoSesudahKg,
    this.keterangan = '',
    this.nomorTransaksi = '',
    this.dibuatOleh = '',
    required this.waktu,
  });

  /// Positif bila stok bertambah, negatif bila berkurang.
  double get perubahanKg => bulat2(saldoSesudahKg - saldoSebelumKg);

  bool get opname => jenis == jenisOpname;

  String get jenisLabel => switch (jenis) {
    jenisHasilGiling => 'Hasil giling',
    jenisOpname => 'Stok opname',
    _ => jenis.replaceAll('_', ' '),
  };

  factory MutasiStok.dariApi(Map<String, dynamic> j) => MutasiStok(
    id: (j['id'] as num).toInt(),
    stok: JenisStok.dariKunci(j['kunci'] as String?),
    jenis: j['jenis'] as String? ?? '',
    saldoSebelumKg: _angka(j['saldo_sebelum_kg']),
    saldoSesudahKg: _angka(j['saldo_sesudah_kg']),
    keterangan: j['keterangan'] as String? ?? '',
    nomorTransaksi: j['nomor_transaksi'] as String? ?? '',
    dibuatOleh: j['dibuat_oleh'] as String? ?? '',
    waktu: DateTime.parse(j['created_at'] as String).toLocal(),
  );
}

double _angka(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

double bulat2(double v) => (v * 100).round() / 100;
