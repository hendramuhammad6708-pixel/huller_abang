library;


double angkaDari(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? 0;
  return 0;
}


String tanggalTampil(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';


String tanggalApi(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

enum JenisPengambilan { sekaligus, berkala }

extension JenisPengambilanX on JenisPengambilan {
  String get label => switch (this) {
    JenisPengambilan.sekaligus => 'Sekaligus',
    JenisPengambilan.berkala => 'Berkala',
  };


  String get nilaiApi => switch (this) {
    JenisPengambilan.sekaligus => 'sekaligus',
    JenisPengambilan.berkala => 'berkala',
  };
}


class PelangganSaldo {
  final int id;
  final String nama;
  final double saldoKg;
  final String kontak;


  final String tipe;

  const PelangganSaldo({
    required this.id,
    required this.nama,
    required this.saldoKg,
    this.kontak = '',
    this.tipe = 'petani',
  });

  PelangganSaldo dikurangi(double kg) => PelangganSaldo(
    id: id,
    nama: nama,
    saldoKg: saldoKg - kg,
    kontak: kontak,
    tipe: tipe,
  );

  String get tipeLabel => switch (tipe) {
    'pengepul' => 'Pengepul',
    'milik_huller' => 'Milik Huller',
    _ => 'Petani',
  };


  String get keterangan => kontak.isEmpty ? tipeLabel : '$tipeLabel · $kontak';

  factory PelangganSaldo.dariApi(Map<String, dynamic> j) => PelangganSaldo(
    id: j['id'] as int,
    nama: (j['nama'] ?? '').toString(),
    saldoKg: angkaDari(j['saldo_kg']),
    kontak: (j['kontak'] ?? '').toString(),
    tipe: (j['tipe_pelanggan'] ?? 'petani').toString(),
  );
}


class HasilPengambilan {
  final double diambilKg;
  final double sisaSaldoKg;
  const HasilPengambilan({required this.diambilKg, required this.sisaSaldoKg});
}


class PengambilanGagal implements Exception {
  final int status;
  final String pesan;


  final Map<String, String> errors;

  const PengambilanGagal(this.status, this.pesan, [this.errors = const {}]);

  @override
  String toString() => pesan;
}