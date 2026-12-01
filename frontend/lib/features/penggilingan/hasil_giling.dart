import '../pengaturan/pengaturan_controller.dart';
import 'padi_masuk_validator.dart';

/// Hasil hitung otomatis satu penggilingan, dipakai kartu kalkulasi di form.
/// Rumus bagi hasil sama dengan backend (POST /padi-masuk/{id}/hasil-giling):
/// upah = beras x persen_upah; hak operator = upah x persen_hak_operator;
/// upah owner = upah - hak operator; bagian pelanggan = beras - upah.
class KalkulasiGiling {
  final double berasBersihKg;
  final double? beratKeringKg;
  final double persenUpah;
  final double persenOperator;
  final BagiHasil bagi;

  const KalkulasiGiling._({
    required this.berasBersihKg,
    required this.beratKeringKg,
    required this.persenUpah,
    required this.persenOperator,
    required this.bagi,
  });

  factory KalkulasiGiling.hitung({
    required double berasBersihKg,
    required double? beratKeringKg,
    required double persenUpah,
    required double persenOperator,
  }) => KalkulasiGiling._(
    berasBersihKg: berasBersihKg,
    beratKeringKg: beratKeringKg,
    persenUpah: persenUpah,
    persenOperator: persenOperator,
    bagi: BagiHasil.hitung(berasBersihKg, persenUpah, persenOperator),
  );

  /// Rendemen = beras bersih / berat kering x 100 (2 desimal, seperti server).
  /// Null bila berat kering belum tercatat.
  double? get rendemenPersen {
    final kering = beratKeringKg;
    if (kering == null || kering <= 0) return null;
    return (berasBersihKg / kering * 100 * 100).round() / 100;
  }

  /// Rendemen penggilingan padi umumnya 55–70%; di luar itu kemungkinan
  /// salah ketik berat, jadi ditandai di kartu (tidak memblokir simpan).
  bool get rendemenTidakWajar {
    final r = rendemenPersen;
    return r != null && (r < rendemenWajarMin || r > rendemenWajarMaks);
  }

  static const rendemenWajarMin = 50.0;
  static const rendemenWajarMaks = 75.0;
}

/// Validator klien form hasil giling; aturan mengikuti SimpanHasilGilingRequest.
class HasilGilingValidator {
  static double? parseBerat(String? v) => PadiMasukValidator.parseBerat(v);

  /// Beras bersih wajib, angka > 0, dan tidak mungkin melebihi berat kering.
  static String? beratBeras(String? v, {double? beratKeringKg}) {
    if ((v ?? '').trim().isEmpty) return 'Berat beras bersih wajib diisi';
    final n = parseBerat(v);
    if (n == null) return 'Berat beras bersih harus berupa angka';
    if (n <= 0) return 'Berat beras bersih harus lebih dari 0';
    if (n > 99999999.99) return 'Berat beras bersih terlalu besar';
    if (beratKeringKg != null && beratKeringKg > 0 && n > beratKeringKg) {
      return 'Tidak boleh melebihi berat kering padi';
    }
    return null;
  }

  /// Tanggal giling: tidak di masa depan dan tidak sebelum padi masuk.
  static String? tanggal(
    DateTime? d, {
    required DateTime tanggalMasuk,
    DateTime? sekarang,
  }) {
    if (d == null) return 'Tanggal giling wajib diisi';
    final now = sekarang ?? DateTime.now();
    final tgl = DateTime(d.year, d.month, d.day);
    if (tgl.isAfter(DateTime(now.year, now.month, now.day))) {
      return 'Tanggal giling tidak boleh di masa depan';
    }
    final masuk = DateTime(
      tanggalMasuk.year,
      tanggalMasuk.month,
      tanggalMasuk.day,
    );
    if (tgl.isBefore(masuk)) {
      return 'Tanggal giling tidak boleh sebelum tanggal padi masuk';
    }
    return null;
  }

  static String? catatan(String? v) => PadiMasukValidator.catatan(v);
}
