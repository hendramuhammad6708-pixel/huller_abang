/// Persentase gaya Indonesia: 5%, 2,5% (bukan 5.0% atau 2.5%).
String formatPersenBagiHasil(double nilai) {
  final teks = nilai.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '');
  final bersih = teks.endsWith('.') ? teks.substring(0, teks.length - 1) : teks;
  return '${bersih.replaceAll('.', ',')}%';
}
