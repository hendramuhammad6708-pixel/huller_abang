import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../core/ui.dart';

class RincianBagiHasilPage extends StatelessWidget {
  const RincianBagiHasilPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: LayoutBuilder(
        builder: (context, batas) {
          final samping = jarakSamping(batas.maxWidth);

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(samping, 16, samping, 0),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _header(),
                    const SizedBox(height: 20),
                    const JudulBagian('Ringkasan pembagian'),
                    _ringkasan(),
                    const SizedBox(height: 22),
                    const JudulBagian('Komponen bagi hasil'),
                    _komponen(),
                    const SizedBox(height: 22),
                    _informasiPerhitungan(),
                    const SizedBox(height: 22),
                    const KeadaanKosong(
                      icon: Icons.receipt_long_rounded,
                      judul: 'Belum ada rincian bagi hasil',
                      pesan:
                          'Rincian akan muncul setelah tersedia data '
                          'beras bersih dari proses penggilingan.',
                    ),
                    const SizedBox(height: 32),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _header() {
    return PanelHero(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Rincian Bagi Hasil',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Lencana(
                'SPRINT 3',
                latar: Colors.white,
                warna: AppColors.primaryDark,
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Pantau pembagian hasil penggilingan secara terperinci '
            'dan transparan.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: Colors.white,
                  size: 17,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Perhitungan final berdasarkan berat beras bersih.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ringkasan() {
    return LayoutBuilder(
      builder: (context, batas) {
        final lebar = (batas.maxWidth - 10) / 2;

        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              width: lebar,
              child: _kartuRingkasan(
                icon: Icons.grass_rounded,
                judul: 'Beras bersih',
                nilai: '—',
                keterangan: 'Belum tersedia',
                warna: AppColors.primary,
                latar: AppColors.mint,
              ),
            ),
            SizedBox(
              width: lebar,
              child: _kartuRingkasan(
                icon: Icons.percent_rounded,
                judul: 'Total upah',
                nilai: '—',
                keterangan: 'Mengikuti pengaturan',
                warna: AppColors.gold,
                latar: AppColors.goldSoft,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _kartuRingkasan({
    required IconData icon,
    required String judul,
    required String nilai,
    required String keterangan,
    required Color warna,
    required Color latar,
  }) {
    return KartuApp(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IkonKotak(
            icon,
            latar: latar,
            warna: warna,
            ukuran: 38,
          ),
          const SizedBox(height: 13),
          Text(
            judul,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            nilai,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            keterangan,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _komponen() {
    return KartuApp(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _barisKomponen(
            icon: Icons.person_rounded,
            judul: 'Bagian pelanggan',
            deskripsi: 'Sisa beras setelah pembagian upah',
          ),
          const Divider(height: 24, color: AppColors.border),
          _barisKomponen(
            icon: Icons.engineering_rounded,
            judul: 'Hak operator',
            deskripsi: 'Bagian operator dari upah huller',
          ),
          const Divider(height: 24, color: AppColors.border),
          _barisKomponen(
            icon: Icons.factory_rounded,
            judul: 'Hak huller',
            deskripsi: 'Sisa upah setelah bagian operator',
          ),
          const Divider(height: 24, color: AppColors.border),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total pembagian',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              Text(
                '—',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _barisKomponen({
    required IconData icon,
    required String judul,
    required String deskripsi,
  }) {
    return Row(
      children: [
        IkonKotak(
          icon,
          ukuran: 40,
          latar: AppColors.background,
          warna: AppColors.primary,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                judul,
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                deskripsi,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
        const Text(
          '—',
          style: TextStyle(
            color: AppColors.textMuted,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  Widget _informasiPerhitungan() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.blueSoft.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(AppRadius.sedang),
        border: Border.all(
          color: AppColors.blue.withValues(alpha: 0.16),
        ),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lightbulb_outline_rounded,
            color: AppColors.blue,
            size: 21,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Informasi perhitungan',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Upah huller dihitung dari persentase beras bersih. '
                  'Hak operator merupakan bagian dari upah tersebut, '
                  'sedangkan hak huller adalah sisa upah.',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
