/// Validator klien untuk form stok opname.
class OpnameValidator {
  static final _pola = RegExp(r'^\d+([.,]\d{1,2})?$');

  /// Maksimal 2 desimal, sehingga "1.250" (maksudnya seribu dua ratus lima
  /// puluh) ditolak, bukan diam-diam terbaca 1,25 kg.
  static double? parseKg(String? v) {
    final s = (v ?? '').trim();
    return _pola.hasMatch(s) ? double.parse(s.replaceAll(',', '.')) : null;
  }

  /// Nol diperbolehkan: stok fisik memang bisa habis.
  static String? stokFisik(String? v) {
    if ((v ?? '').trim().isEmpty) return 'Stok fisik wajib diisi';
    final n = parseKg(v);
    if (n == null) return 'Isi angka tanpa titik ribuan, mis. 1250,5';
    if (n > 99999999.99) return 'Stok fisik terlalu besar';
    return null;
  }

  static String? keterangan(String? v, {required bool adaSelisih}) {
    final s = (v ?? '').trim();
    if (adaSelisih && s.isEmpty) return 'Jelaskan penyebab selisih';
    if (s.length > 255) return 'Keterangan maksimal 255 karakter';
    return null;
  }
}
