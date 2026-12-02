import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../core/ui.dart';
import '../../pelanggan/widgets/format.dart';
import '../format.dart';
import '../models/rendemen_kelas.dart';
import '../services/bagi_hasil_service.dart';

class RendemenPerKelasPage extends StatefulWidget {
  final BagiHasilService service;

  RendemenPerKelasPage({super.key, BagiHasilService? service})
    : service = service ?? BagiHasilService();

  @override
  State<RendemenPerKelasPage> createState() => _RendemenPerKelasPageState();
}

class _RendemenPerKelasPageState extends State<RendemenPerKelasPage> {
  DataRendemen? _data;
  bool _memuat = true;
  String? _galat;
  int? _statusGalat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    if (!mounted) return;
    setState(() {
      _memuat = true;
      _galat = null;
      _statusGalat = null;
    });
    try {
      final hasil = await Future.wait([
        widget.service.muatNamaKelas(),
        widget.service.muatTransaksiGiling(),
      ]);
      final namaKelas = hasil[0] as Map<int, String>;
      final transaksi = hasil[1] as List<Map<String, dynamic>>;
      final data = DataRendemen.dariApi(items: transaksi, namaKelas: namaKelas);
      if (!mounted) return;
      setState(() => _data = data);
    } on GalatBagiHasil catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = e.pesan;
        _statusGalat = e.status;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _galat = 'Tidak dapat memuat data rendemen dari API');
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Rendemen per Kelas')),
      body: SafeArea(
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.symmetric(
                horizontal: jarakSamping(MediaQuery.sizeOf(context).width),
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: 20),
                  _hero(data),
                  const SizedBox(height: 22),
                  const Text(
                    'Ringkasan Rendemen',
                    style: TextStyle(
                      color: AppColors.textDark,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _RingkasanRendemenCard(
                          icon: Icons.grain_outlined,
                          judul: 'Total Berat Kering',
                          nilai: data == null
                              ? '—'
                              : formatKg(data.totalBeratKeringKg),
                          satuan: '',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _RingkasanRendemenCard(
                          icon: Icons.inventory_2_outlined,
                          judul: 'Total Beras Bersih',
                          nilai: data == null
                              ? '—'
                              : formatKg(data.totalBerasBersihKg),
                          satuan: '',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.sedang),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.percent_rounded,
                          color: AppColors.primary,
                          size: 26,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Rata-rata Rendemen',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 5),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  data == null || data.rendemenRataRata == null
                                      ? '—'
                                      : formatPersenBagiHasil(
                                          data.rendemenRataRata!,
                                        ),
                                  style: const TextStyle(
                                    color: AppColors.textDark,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  JudulBagian(
                    'Rendemen Berdasarkan Kelas',
                    aksi: IconButton(
                      key: const Key('btn-muat-ulang-rendemen'),
                      onPressed: _memuat ? null : _muat,
                      tooltip: 'Muat ulang',
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _daftar(data),
                  const SizedBox(height: 24),
                  _informasiRumus(data),
                  const SizedBox(height: 24),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hero(DataRendemen? data) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.besar),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.analytics_outlined,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Analisis Penggilingan',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Rendemen per Kelas',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Text(
            _memuat
                ? 'Memuat…'
                : data == null
                ? 'Belum tersedia'
                : '${data.items.length} kelas',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Rendemen dihitung berdasarkan perbandingan hasil beras bersih '
            'dengan berat kering padi pada setiap kelas.',
            style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _daftar(DataRendemen? data) {
    if (_memuat) {
      return const KartuApp(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 26),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (_galat != null) {
      return BannerGalat(
        _statusGalat == 404 || _statusGalat == 405
            ? '$_galat (endpoint belum aktif di backend)'
            : _galat!,
        onUlangi: _muat,
      );
    }
    if (data == null || data.items.isEmpty) {
      return KeadaanKosong(
        icon: Icons.bar_chart_rounded,
        judul: 'Data rendemen belum tersedia',
        pesan: data != null && data.jumlahDataTidakValid > 0
            ? '${data.jumlahDataTidakValid} transaksi memiliki berat tidak '
                  'valid. API belum mengirim berat beras bersih yang dapat '
                  'dipakai per kelas.'
            : 'API belum mengirim berat beras bersih per kelas. Berat kering '
                  'hasil penjemuran tidak dipakai sebagai beras bersih.',
        onAksi: _muat,
        labelAksi: 'Muat ulang',
        ikonAksi: Icons.refresh_rounded,
      );
    }

    return KartuApp(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          for (final entri in data.items.asMap().entries) ...[
            if (entri.key > 0)
              const Divider(height: 22, color: AppColors.border),
            _RendemenTile(item: entri.value),
          ],
          if (data.jumlahDataTidakValid > 0) ...[
            const SizedBox(height: 12),
            Text(
              '${data.jumlahDataTidakValid} transaksi dilewati karena '
              'berat tidak valid.',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }

  Widget _informasiRumus(DataRendemen? data) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.blueSoft,
        borderRadius: BorderRadius.circular(AppRadius.sedang),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.blue, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Rumus rendemen: (berat beras bersih ÷ '
                  'berat kering padi) × 100%. '
                  'Perhitungan menggunakan data hasil '
                  'penggilingan, bukan perkiraan.',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                if (data != null &&
                    data.jumlahTransaksiDenganBerasBersih > 0) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${data.jumlahTransaksiDenganBerasBersih} dari '
                    '${data.jumlahTransaksiDibaca} transaksi memiliki '
                    'berat beras bersih aktual.',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RendemenTile extends StatelessWidget {
  final RendemenKelas item;

  const _RendemenTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final persen = item.rendemenPersen;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IkonKotak(
              Icons.grain_rounded,
              ukuran: 38,
              latar: AppColors.goldSoft,
              warna: AppColors.gold,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.namaKelas,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                persen == null ? '—' : formatPersenBagiHasil(persen),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: persen == null ? 0 : (persen / 100).clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: AppColors.border,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Berat kering ${formatKg(item.beratKeringKg)} · '
          'Beras bersih ${formatKg(item.berasBersihKg)} · '
          '${item.jumlahTransaksi} transaksi',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
        ),
      ],
    );
  }
}

class _RingkasanRendemenCard extends StatelessWidget {
  final IconData icon;
  final String judul;
  final String nilai;
  final String satuan;

  const _RingkasanRendemenCard({
    required this.icon,
    required this.judul,
    required this.nilai,
    required this.satuan,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sedang),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(height: 14),
          Text(
            judul,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    nilai,
                    style: const TextStyle(
                      color: AppColors.textDark,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              if (satuan.isNotEmpty) ...[
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    satuan,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
