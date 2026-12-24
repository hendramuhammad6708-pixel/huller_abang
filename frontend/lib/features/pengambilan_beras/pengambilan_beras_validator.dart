import '../pelanggan/widgets/format.dart';

class PengambilanBerasValidator {
  static const _toleransi = 0.0001;


  static double? ubahKeAngka(String? v) {
    if (v == null) return null;
    final t = v.trim().replaceAll(',', '.');
    if (t.isEmpty) return null;
    return double.tryParse(t);
  }

  static String? jumlah(String? v, double saldoKg) {
    if (v == null || v.trim().isEmpty) return 'Jumlah wajib diisi.';
    final n = ubahKeAngka(v);
    if (n == null) return 'Jumlah harus berupa angka.';
    if (n <= 0) return 'Jumlah harus lebih dari 0.';
    if (n > saldoKg + _toleransi) {
      return 'Jumlah melebihi saldo (${formatKg(saldoKg)}).';
    }
    return null;
  }

  static String keInput(double kg) {
    final s = kg.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
    return s.replaceAll('.', ',');
  }
}