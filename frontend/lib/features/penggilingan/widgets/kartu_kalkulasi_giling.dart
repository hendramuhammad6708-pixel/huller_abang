import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../core/ui.dart';
import '../../pelanggan/widgets/format.dart';
import '../../pengaturan/pengaturan_controller.dart';
import '../hasil_giling.dart';

/// Kartu hasil kalkulasi otomatis di form hasil giling. Diperbarui setiap kali
/// berat beras bersih diketik; [kalkulasi] null berarti isian belum valid.
class KartuKalkulasiGiling extends StatelessWidget {
  final KalkulasiGiling? kalkulasi;

  const KartuKalkulasiGiling({super.key, required this.kalkulasi});

  @override
  Widget build(BuildContext context) {
    final k = kalkulasi;
    return KartuApp(
      key: const Key('kartu-kalkulasi'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              IkonKotak(Icons.calculate_rounded, ukuran: 36),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Hasil Kalkulasi Otomatis',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (k == null)
            const _Kosong()
          else ...[
            _Rendemen(k),
            const SizedBox(height: 14),
            _Baris(
              label: 'Upah huller (${_persen(k.persenUpah)}%)',
              nilai: k.bagi.upahKg,
              kunci: 'kalk-upah',
            ),
            _Baris(
              label: 'Hak operator (${_persen(k.persenOperator)}% upah)',
              nilai: k.bagi.operatorKg,
              kunci: 'kalk-operator',
              menjorok: true,
            ),
            _Baris(
              label: 'Bagian owner',
              nilai: k.bagi.hullerKg,
              kunci: 'kalk-owner',
              menjorok: true,
            ),
            const SizedBox(height: 10),
            _SaldoPelanggan(k.bagi.saldoPelangganKg),
          ],
        ],
      ),
    );
  }
}

class _Kosong extends StatelessWidget {
  const _Kosong();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(AppRadius.kecil),
    ),
    child: const Row(
      children: [
        Icon(Icons.edit_note_rounded, color: AppColors.textMuted),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Isi berat beras bersih untuk melihat rendemen dan bagi hasil.',
            style: TextStyle(color: AppColors.textMuted, height: 1.35),
          ),
        ),
      ],
    ),
  );
}

class _Rendemen extends StatelessWidget {
  final KalkulasiGiling k;

  const _Rendemen(this.k);

  @override
  Widget build(BuildContext context) {
    final r = k.rendemenPersen;
    final aneh = k.rendemenTidakWajar;
    final warna = aneh ? AppColors.gold : AppColors.primary;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: aneh
            ? AppColors.goldSoft
            : AppColors.mint.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(AppRadius.sedang),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Expanded(
                child: Text(
                  'Rendemen',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              Text(
                r == null ? '–' : formatPersenSusut(r, desimal: 2),
                key: const Key('kalk-rendemen'),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: warna,
                ),
              ),
            ],
          ),
          if (r != null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (r / 100).clamp(0, 1).toDouble(),
                minHeight: 8,
                color: warna,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${formatKg(k.berasBersihKg)} beras dari '
              '${formatKg(k.beratKeringKg!)} padi kering',
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ] else
            const Text(
              'Berat kering belum tercatat, rendemen tidak bisa dihitung.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          if (aneh) ...[
            const SizedBox(height: 8),
            const Row(
              key: Key('kalk-peringatan'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: AppColors.gold,
                ),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Rendemen di luar kisaran wajar (50–75%). '
                    'Periksa kembali berat beras bersih.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.gold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  final String label;
  final double nilai;
  final String kunci;
  final bool menjorok;

  const _Baris({
    required this.label,
    required this.nilai,
    required this.kunci,
    this.menjorok = false,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(left: menjorok ? 14 : 0, top: 5, bottom: 5),
    child: Row(
      children: [
        if (menjorok) ...[
          const Icon(
            Icons.subdirectory_arrow_right_rounded,
            size: 16,
            color: AppColors.textMuted,
          ),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: menjorok ? 13 : 14,
              color: menjorok ? AppColors.textMuted : AppColors.textDark,
              fontWeight: menjorok ? FontWeight.w500 : FontWeight.w600,
            ),
          ),
        ),
        Text(
          formatKg(nilai),
          key: Key(kunci),
          style: TextStyle(
            fontSize: menjorok ? 13 : 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
      ],
    ),
  );
}

/// Angka yang paling dicari: berapa beras yang masuk saldo pelanggan.
class _SaldoPelanggan extends StatelessWidget {
  final double kg;

  const _SaldoPelanggan(this.kg);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      gradient: gradienHero,
      borderRadius: BorderRadius.circular(AppRadius.sedang),
    ),
    child: Row(
      children: [
        const Icon(Icons.account_balance_wallet_rounded, color: Colors.white),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'Masuk saldo pelanggan',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            formatKg(kg),
            key: const Key('kalk-saldo'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Persen untuk label: 5 → "5", 5.5 → "5,5".
String _persen(double v) => formatPersen(v).replaceAll('.', ',');
