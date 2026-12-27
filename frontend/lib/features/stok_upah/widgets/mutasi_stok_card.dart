import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../core/ui.dart';
import '../../pelanggan/widgets/format.dart';
import '../models/stok_upah.dart';

/// Perubahan stok dengan tanda: "+32,50 kg", "−5 kg", "0 kg".
String formatPerubahan(double kg) =>
    kg == 0 ? formatKg(0) : '${kg > 0 ? '+' : '−'}${formatKg(kg.abs())}';

/// Satu mutasi stok upah: sumber, perubahan, dan saldo setelahnya.
class MutasiStokCard extends StatelessWidget {
  final MutasiStok mutasi;

  const MutasiStokCard({super.key, required this.mutasi});

  @override
  Widget build(BuildContext context) {
    final m = mutasi;
    final naik = m.perubahanKg >= 0;
    final jam =
        '${m.waktu.hour.toString().padLeft(2, '0')}.'
        '${m.waktu.minute.toString().padLeft(2, '0')}';
    // Tanpa keterangan, nomor transaksi tetap memberi tahu asal mutasi
    final detail = m.keterangan.isEmpty ? m.nomorTransaksi : m.keterangan;
    const teksKecil = TextStyle(fontSize: 12.5, color: AppColors.textMuted);

    return KartuApp(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          m.opname
              ? const IkonKotak(
                  Icons.fact_check_outlined,
                  latar: AppColors.blueSoft,
                  warna: AppColors.blue,
                )
              : const IkonKotak(Icons.grain_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        m.jenisLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 120),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          formatPerubahan(m.perubahanKg),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: naik ? AppColors.primary : AppColors.danger,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (m.stok != null)
                  Lencana(
                    m.stok!.label,
                    latar: m.stok == JenisStok.owner
                        ? AppColors.mint
                        : AppColors.goldSoft,
                    warna: m.stok == JenisStok.owner
                        ? AppColors.mintText
                        : AppColors.gold,
                  ),
                if (detail.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(detail, style: teksKecil),
                ],
                const SizedBox(height: 4),
                Text(
                  'Saldo ${formatKg(m.saldoSesudahKg)} · $jam'
                  '${m.dibuatOleh.isEmpty ? '' : ' · ${m.dibuatOleh}'}',
                  style: teksKecil,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
