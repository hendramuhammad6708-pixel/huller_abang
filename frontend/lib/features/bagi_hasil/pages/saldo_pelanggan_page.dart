import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../core/ui.dart';
import '../../pelanggan/widgets/format.dart';
import '../models/saldo_pelanggan.dart';
import '../services/bagi_hasil_service.dart';

class SaldoPelangganPage extends StatefulWidget {
  final BagiHasilService service;

  SaldoPelangganPage({super.key, BagiHasilService? service})
    : service = service ?? BagiHasilService();

  @override
  State<SaldoPelangganPage> createState() => _SaldoPelangganPageState();
}

class _SaldoPelangganPageState extends State<SaldoPelangganPage> {
  List<PelangganRingkas> _pelanggan = [];
  PelangganRingkas? _terpilih;
  RiwayatSaldoPelanggan? _riwayat;

  bool _memuatDaftar = true;
  bool _memuatRiwayat = false;
  String? _galatDaftar;
  String? _galatRiwayat;
  int? _statusGalatDaftar;
  int? _statusGalatRiwayat;

  @override
  void initState() {
    super.initState();
    _muatDaftar();
  }

  Future<void> _muatDaftar() async {
    if (!mounted) return;
    setState(() {
      _memuatDaftar = true;
      _galatDaftar = null;
      _statusGalatDaftar = null;
    });
    try {
      final daftar = await widget.service.muatPelanggan();
      if (!mounted) return;
      setState(() => _pelanggan = daftar);
    } on GalatBagiHasil catch (e) {
      if (!mounted) return;
      setState(() {
        _galatDaftar = e.pesan;
        _statusGalatDaftar = e.status;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _galatDaftar = 'Tidak dapat memuat daftar pelanggan');
    } finally {
      if (mounted) setState(() => _memuatDaftar = false);
    }
  }

  Future<void> _pilih(PelangganRingkas pelanggan) async {
    if (!mounted) return;
    setState(() {
      _terpilih = pelanggan;
      _riwayat = null;
      _galatRiwayat = null;
      _memuatRiwayat = true;
    });
    try {
      final riwayat = await widget.service.muatRiwayat(pelanggan.id);
      if (!mounted) return;
      setState(() => _riwayat = riwayat);
    } on GalatBagiHasil catch (e) {
      if (!mounted) return;
      setState(() {
        _galatRiwayat = e.pesan;
        _statusGalatRiwayat = e.status;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _galatRiwayat = 'Tidak dapat memuat riwayat pelanggan');
    } finally {
      if (mounted) setState(() => _memuatRiwayat = false);
    }
  }

  String get _saldoTampilan {
    if (_memuatRiwayat && _terpilih != null) return 'Memuat…';
    final riwayat = _riwayat;
    if (riwayat != null && riwayat.saldoTersedia) {
      return formatKg(riwayat.pelanggan.saldoKg!);
    }
    return 'Belum tersedia';
  }

  String get _keteranganSaldo {
    final riwayat = _riwayat;
    if (riwayat != null && riwayat.saldoTersedia) {
      return 'Saldo aktual dari API untuk ${riwayat.pelanggan.nama}.';
    }
    return 'API belum mengirim saldo agregat. Saldo tidak dihitung dari '
        'berat padi masuk.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Saldo Pelanggan')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: jarakSamping(constraints.maxWidth),
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      const SizedBox(height: 20),
                      _hero(),
                      const SizedBox(height: 22),
                      const Text(
                        'Ringkasan Saldo',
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
                            child: _RingkasanCard(
                              icon: Icons.people_outline,
                              judul: 'Jumlah Pelanggan',
                              nilai: _memuatDaftar
                                  ? '…'
                                  : '${_pelanggan.length}',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _RingkasanCard(
                              icon: Icons.receipt_long_outlined,
                              judul: 'Total Transaksi',
                              nilai: _riwayat == null
                                  ? '—'
                                  : '${_riwayat!.total}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Daftar Pelanggan',
                        style: TextStyle(
                          color: AppColors.textDark,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _daftarPelanggan(),
                      const SizedBox(height: 24),
                      const Text(
                        'Riwayat Transaksi',
                        style: TextStyle(
                          color: AppColors.textDark,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _riwayatTransaksi(),
                      const SizedBox(height: 24),
                    ]),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _hero() {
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
                  Icons.account_balance_wallet_outlined,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Keuangan Pelanggan',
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
          Text(
            _terpilih == null ? 'Saldo Pelanggan' : _terpilih!.nama,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _saldoTampilan,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _keteranganSaldo,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _daftarPelanggan() {
    if (_memuatDaftar) {
      return const KartuApp(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 26),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (_galatDaftar != null) {
      return BannerGalat(
        _statusGalatDaftar == 404 || _statusGalatDaftar == 405
            ? '$_galatDaftar (endpoint belum aktif di backend)'
            : _galatDaftar!,
        onUlangi: _muatDaftar,
      );
    }
    if (_pelanggan.isEmpty) {
      return const KeadaanKosong(
        icon: Icons.people_outline_rounded,
        judul: 'Belum ada pelanggan',
        pesan:
            'Daftar pelanggan berasal dari API. Tambahkan pelanggan '
            'terlebih dahulu sebelum melihat saldo.',
      );
    }

    return KartuApp(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (final entri in _pelanggan.asMap().entries) ...[
            if (entri.key > 0)
              const Divider(indent: 68, height: 1, color: AppColors.border),
            _PelangganTile(
              pelanggan: entri.value,
              terpilih: _terpilih?.id == entri.value.id,
              onTap: () => _pilih(entri.value),
            ),
          ],
        ],
      ),
    );
  }

  Widget _riwayatTransaksi() {
    if (_terpilih == null) {
      return const KeadaanKosong(
        icon: Icons.history_rounded,
        judul: 'Pilih pelanggan terlebih dahulu',
        pesan:
            'Riwayat dan saldo akan ditampilkan dari API setelah '
            'satu pelanggan dipilih.',
      );
    }
    if (_memuatRiwayat) {
      return const KartuApp(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 26),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (_galatRiwayat != null) {
      return BannerGalat(
        _statusGalatRiwayat == 404 || _statusGalatRiwayat == 405
            ? '$_galatRiwayat (endpoint belum aktif di backend)'
            : _galatRiwayat!,
        onUlangi: () => _pilih(_terpilih!),
      );
    }
    final riwayat = _riwayat;
    if (riwayat == null) {
      return const KeadaanKosong(
        icon: Icons.cloud_off_rounded,
        judul: 'Riwayat belum dimuat',
        pesan: 'Tekan pelanggan untuk memuat riwayat transaksi dari API.',
      );
    }
    if (riwayat.items.isEmpty) {
      return KeadaanKosong(
        icon: Icons.receipt_long_rounded,
        judul: 'Belum ada transaksi',
        pesan:
            '${riwayat.pelanggan.nama} belum memiliki transaksi yang '
            'tercatat di API.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KartuApp(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                riwayat.pelanggan.nama,
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                [
                  if (riwayat.pelanggan.kontak != null)
                    riwayat.pelanggan.kontak!,
                  if (riwayat.pelanggan.tipe != null)
                    _labelTipe(riwayat.pelanggan.tipe!),
                  if (riwayat.pelanggan.statusTerakhir != null)
                    riwayat.pelanggan.statusTerakhir!,
                ].join(' · '),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                riwayat.saldoTersedia
                    ? 'Saldo: ${formatKg(riwayat.pelanggan.saldoKg!)}'
                    : 'Saldo agregat belum tersedia dari API',
                style: TextStyle(
                  color: riwayat.saldoTersedia
                      ? AppColors.primary
                      : AppColors.textMuted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final transaksi in riwayat.items) ...[
          _TransaksiTile(transaksi: transaksi),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  String _labelTipe(String tipe) => switch (tipe) {
    'petani' => 'Petani',
    'pengepul' => 'Pengepul',
    'milik_huller' => 'Milik Huller',
    _ => tipe,
  };
}

class _PelangganTile extends StatelessWidget {
  final PelangganRingkas pelanggan;
  final bool terpilih;
  final VoidCallback onTap;

  const _PelangganTile({
    required this.pelanggan,
    required this.terpilih,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: Key('pelanggan-${pelanggan.id}'),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      leading: IkonKotak(
        Icons.person_outline_rounded,
        ukuran: 40,
        latar: terpilih ? AppColors.mint : AppColors.background,
        warna: AppColors.primary,
      ),
      title: Text(
        pelanggan.nama,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.textDark,
          fontWeight: FontWeight.w700,
          fontSize: 13.5,
        ),
      ),
      subtitle: Text(
        [
          pelanggan.kontak ?? '',
          pelanggan.saldoKg == null
              ? 'Saldo belum tersedia'
              : formatKg(pelanggan.saldoKg!),
        ].where((e) => e.isNotEmpty).join(' · '),
        style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5),
      ),
      trailing: Icon(
        terpilih
            ? Icons.radio_button_checked_rounded
            : Icons.radio_button_unchecked_rounded,
        color: AppColors.primary,
        size: 20,
      ),
    );
  }
}

class _TransaksiTile extends StatelessWidget {
  final TransaksiPelanggan transaksi;

  const _TransaksiTile({required this.transaksi});

  @override
  Widget build(BuildContext context) {
    return KartuApp(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IkonKotak(
            Icons.grain_outlined,
            ukuran: 38,
            latar: AppColors.mint,
            warna: AppColors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaksi.nomorTransaksi ?? 'Transaksi #${transaksi.id}',
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${transaksi.tanggalTampilan}'
                  '${transaksi.kelasNama == null ? '' : ' · ${transaksi.kelasNama}'}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (transaksi.status.isNotEmpty) Lencana(transaksi.status),
                    if (transaksi.beratBersihKg != null)
                      Lencana(
                        formatKg(transaksi.beratBersihKg!),
                        latar: AppColors.goldSoft,
                        warna: AppColors.gold,
                      ),
                    if (transaksi.saldoPelangganKg != null)
                      Lencana(
                        'Saldo ${formatKg(transaksi.saldoPelangganKg!)}',
                        latar: AppColors.mint,
                        warna: AppColors.primary,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RingkasanCard extends StatelessWidget {
  final IconData icon;
  final String judul;
  final String nilai;

  const _RingkasanCard({
    required this.icon,
    required this.judul,
    required this.nilai,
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
          Text(
            nilai,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
