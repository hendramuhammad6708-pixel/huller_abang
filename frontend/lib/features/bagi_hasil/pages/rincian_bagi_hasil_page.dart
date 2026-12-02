import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../core/ui.dart';
import '../../pelanggan/widgets/format.dart';
import '../format.dart';
import '../models/rincian_bagi_hasil.dart';
import '../services/bagi_hasil_service.dart';

enum _KeadaanRincian { awal, memuat, berhasil, galat }

class RincianBagiHasilPage extends StatefulWidget {
  final BagiHasilService service;

  RincianBagiHasilPage({super.key, BagiHasilService? service})
    : service = service ?? BagiHasilService();

  @override
  State<RincianBagiHasilPage> createState() => _RincianBagiHasilPageState();
}

class _RincianBagiHasilPageState extends State<RincianBagiHasilPage> {
  final _form = GlobalKey<FormState>();
  final _berat = TextEditingController();

  _KeadaanRincian _keadaan = _KeadaanRincian.awal;
  RincianBagiHasil? _hasil;
  PengaturanBagiHasil? _pengaturan;
  String? _galat;
  int? _statusGalat;
  bool _memuatPengaturan = true;

  @override
  void initState() {
    super.initState();
    _muatPengaturan();
  }

  @override
  void dispose() {
    _berat.dispose();
    super.dispose();
  }

  Future<void> _muatPengaturan() async {
    if (!mounted) return;
    setState(() => _memuatPengaturan = true);
    try {
      final data = await widget.service.muatPengaturan();
      if (mounted) setState(() => _pengaturan = data);
    } on GalatBagiHasil {
      // Halaman tetap bisa memakai pengaturan milik backend saat hitung.
      if (mounted) setState(() => _pengaturan = null);
    } catch (_) {
      if (mounted) setState(() => _pengaturan = null);
    } finally {
      if (mounted) setState(() => _memuatPengaturan = false);
    }
  }

  Future<void> _hitung() async {
    if (!_form.currentState!.validate()) return;
    final berat = _parseBerat(_berat.text);
    if (berat == null || berat <= 0) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _keadaan = _KeadaanRincian.memuat;
      _galat = null;
      _statusGalat = null;
    });

    try {
      final hasil = await widget.service.hitungRincian(beratBersihKg: berat);
      if (!mounted) return;
      setState(() {
        _hasil = hasil;
        _keadaan = _KeadaanRincian.berhasil;
      });
    } on GalatBagiHasil catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = e.pesan;
        _statusGalat = e.status;
        _keadaan = _KeadaanRincian.galat;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _galat = 'Tidak dapat menghitung rincian bagi hasil';
        _keadaan = _KeadaanRincian.galat;
      });
    }
  }

  double? _parseBerat(String nilai) =>
      double.tryParse(nilai.trim().replaceAll(',', '.'));

  String? _validasiBerat(String? nilai) {
    final angka = _parseBerat(nilai ?? '');
    if (angka == null) return 'Berat beras bersih wajib berupa angka';
    if (angka <= 0) return 'Berat beras bersih harus lebih dari 0';
    if (angka > 99999999.99) return 'Berat beras bersih terlalu besar';
    return null;
  }

  String get _keteranganUpah {
    final hasil = _hasil;
    if (hasil != null) {
      return 'Upah ${formatPersenBagiHasil(hasil.persenUpah)} dari beras bersih';
    }
    final persen = _pengaturan?.persenUpah;
    if (persen != null) return 'Pengaturan: ${formatPersenBagiHasil(persen)}';
    if (_memuatPengaturan) return 'Memuat pengaturan…';
    return 'Persentase belum tersedia';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Rincian Bagi Hasil')),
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
                    const SizedBox(height: 18),
                    _formHitung(),
                    if (_keadaan == _KeadaanRincian.memuat) ...[
                      const SizedBox(height: 14),
                      const LinearProgressIndicator(minHeight: 3),
                      const SizedBox(height: 6),
                      const Text(
                        'Menghubungi API bagi hasil…',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                    if (_keadaan == _KeadaanRincian.galat) ...[
                      const SizedBox(height: 14),
                      BannerGalat(
                        _statusGalat == 404 || _statusGalat == 405
                            ? '${_galat ?? 'Endpoint belum tersedia'} '
                                  '(endpoint belum aktif di backend)'
                            : (_galat ?? 'Permintaan gagal'),
                        onUlangi: _hitung,
                      ),
                    ],
                    const SizedBox(height: 22),
                    const JudulBagian('Komponen bagi hasil'),
                    _komponen(),
                    const SizedBox(height: 22),
                    _informasiPerhitungan(),
                    if (_keadaan == _KeadaanRincian.awal)
                      const KeadaanKosong(
                        icon: Icons.receipt_long_rounded,
                        judul: 'Belum ada rincian bagi hasil',
                        pesan:
                            'Masukkan berat beras bersih lalu tekan Hitung. '
                            'Angka tampil berasal dari respons API, bukan '
                            'data contoh.',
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
            style: TextStyle(color: Colors.white, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded, color: Colors.white, size: 17),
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

  Widget _formHitung() {
    return KartuApp(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Hitung dari beras bersih',
              style: TextStyle(
                color: AppColors.textDark,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Gunakan berat beras bersih hasil penggilingan yang sebenarnya.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 11.5),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('field-berat-bersih'),
              controller: _berat,
              validator: _validasiBerat,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Berat beras bersih',
                hintText: 'Kg',
                suffixText: 'kg',
                prefixIcon: Icon(Icons.scale_outlined),
              ),
            ),
            const SizedBox(height: 14),
            TombolUtama(
              key: const Key('btn-hitung-rincian'),
              label: 'Hitung rincian',
              icon: Icons.calculate_outlined,
              onPressed: _hitung,
              memuat: _keadaan == _KeadaanRincian.memuat,
              labelMemuat: 'Menghitung…',
            ),
            const SizedBox(height: 8),
            const Text(
              'Hasil dihitung backend dan tidak disimpan sebagai transaksi.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ringkasan() {
    final hasil = _hasil;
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
                nilai: hasil == null ? '—' : formatKg(hasil.beratBersihKg),
                keterangan: hasil == null
                    ? 'Belum dihitung'
                    : 'Dari respons API',
                warna: AppColors.primary,
                latar: AppColors.mint,
              ),
            ),
            SizedBox(
              width: lebar,
              child: _kartuRingkasan(
                icon: Icons.percent_rounded,
                judul: 'Total upah',
                nilai: hasil == null ? '—' : formatKg(hasil.upahKg),
                keterangan: _keteranganUpah,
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
          IkonKotak(icon, latar: latar, warna: warna, ukuran: 38),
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
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              nilai,
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 23,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            keterangan,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 10.5),
          ),
        ],
      ),
    );
  }

  Widget _komponen() {
    final hasil = _hasil;
    return KartuApp(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _barisKomponen(
            icon: Icons.person_rounded,
            judul: 'Bagian pelanggan',
            deskripsi: hasil == null
                ? 'Sisa beras setelah pembagian upah'
                : 'Saldo beras untuk pelanggan',
            nilai: hasil == null ? '—' : formatKg(hasil.saldoPelangganKg),
          ),
          const Divider(height: 24, color: AppColors.border),
          _barisKomponen(
            icon: Icons.engineering_rounded,
            judul: 'Hak operator',
            deskripsi: hasil == null
                ? 'Bagian operator dari upah huller'
                : '${formatPersenBagiHasil(hasil.persenHakOperator)} dari upah',
            nilai: hasil == null ? '—' : formatKg(hasil.operatorKg),
          ),
          const Divider(height: 24, color: AppColors.border),
          _barisKomponen(
            icon: Icons.factory_rounded,
            judul: 'Hak huller',
            deskripsi: 'Sisa upah setelah bagian operator',
            nilai: hasil == null ? '—' : formatKg(hasil.hullerKg),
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
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  hasil == null
                      ? '—'
                      : formatKg(
                          hasil.saldoPelangganKg +
                              hasil.operatorKg +
                              hasil.hullerKg,
                        ),
                  style: TextStyle(
                    color: hasil == null
                        ? AppColors.textMuted
                        : AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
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
    required String nilai,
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
        const SizedBox(width: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            nilai,
            style: TextStyle(
              color: nilai == '—' ? AppColors.textMuted : AppColors.primary,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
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
        border: Border.all(color: AppColors.blue.withValues(alpha: 0.16)),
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
