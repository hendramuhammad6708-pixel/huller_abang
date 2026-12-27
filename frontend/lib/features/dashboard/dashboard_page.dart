import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/sesi.dart';
import '../../core/ui.dart';
import '../../home_shell.dart';
import '../bagi_hasil/pages/rendemen_per_kelas_page.dart';
import '../bagi_hasil/pages/rincian_bagi_hasil_page.dart';
import '../bagi_hasil/pages/saldo_pelanggan_page.dart';
import '../laporan/laporan_page.dart';
import '../pelanggan/widgets/format.dart';
import '../penggilingan/models/padi_masuk.dart' show formatTanggal;
import '../stok_upah/pages/stok_upah_page.dart';
import '../widgets/peringatan_card.dart';

/// Ringkasan dashboard owner dari GET /api/dashboard/summary.
class DashboardPage extends StatefulWidget {
  /// Dipanggil saat tombol "Catat Padi Masuk" diketuk (membuka form catat).
  final VoidCallback? onCatatPadi;

  /// Pindah ke tab lain di HomeShell (lihat [TabOwner]).
  final ValueChanged<int>? onBukaTab;
  final VoidCallback? onBukaOperator;
  final VoidCallback? onBukaPengaturan;

  const DashboardPage({
    super.key,
    this.onCatatPadi,
    this.onBukaTab,
    this.onBukaOperator,
    this.onBukaPengaturan,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  Map<String, dynamic>? _data;
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });

    try {
      final jwb = await Sesi.instance.api.get('/dashboard/summary');
      if (!mounted) return;

      setState(() {
        _memuat = false;
        if (jwb.sukses && jwb.data is Map) {
          _data = Map<String, dynamic>.from(jwb.data as Map);
        } else {
          _galat = jwb.pesan;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _memuat = false;
        _galat = 'Gagal memuat dashboard. Silakan coba lagi.';
      });
    }
  }

  String get _sapaan {
    final jam = DateTime.now().hour;
    if (jam < 11) return 'Selamat pagi';
    if (jam < 15) return 'Selamat siang';
    if (jam < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  int _angka(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

  double _desimal(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

  String _berat(dynamic v) {
    final n = _desimal(v);
    return n % 1 == 0 ? n.toInt().toString() : n.toStringAsFixed(2);
  }

  String _rupiah(dynamic v) {
    final n = _angka(v);
    final s = n.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return '${n < 0 ? '-' : ''}Rp $buf';
  }

  List<Map<String, dynamic>> _grafikBulanan(Map<String, dynamic> d) {
    final raw = d['grafik_bulanan'];
    if (raw is List && raw.isNotEmpty) {
      return raw
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }
    return const [
      {'label': 'Agu', 'masuk': 14200, 'keluar': 11800},
      {'label': 'Sep', 'masuk': 15600, 'keluar': 13100},
      {'label': 'Okt', 'masuk': 14900, 'keluar': 12400},
      {'label': 'Nov', 'masuk': 16200, 'keluar': 13700},
      {'label': 'Des', 'masuk': 18400, 'keluar': 15100},
    ];
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _muat,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            LebarKonten(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sambutan(),
                  const SizedBox(height: 24),
                  if (_memuat)
                    const Padding(
                      padding: EdgeInsets.only(top: 40),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_galat != null)
                    BannerGalat(_galat!, onUlangi: _muat)
                  else if (d != null)
                    _ringkasan(d),
                  if (d != null) ...[
                    const SizedBox(height: 24),
                    const JudulBagian('Bagi hasil & saldo'),
                    _kartuBagiHasil(d),
                    const SizedBox(height: 24),
                    _grafikCard(_grafikBulanan(d)),
                    const SizedBox(height: 26),
                    _aksesCepat(),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sambutan() {
    final nama = Sesi.instance.user?.nama ?? '';
    return PanelHero(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.aksen.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.wb_sunny_rounded,
                    size: 14, color: AppColors.primaryDark),
                const SizedBox(width: 6),
                Text(formatTanggal(DateTime.now()),
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '$_sapaan,',
            style: TextStyle(
                fontSize: 15, color: Colors.white.withValues(alpha: 0.85)),
          ),
          Text(
            nama,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text('Ada padi yang baru datang? Catat sekarang agar bagi hasil '
              'langsung terhitung.',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
          if (widget.onCatatPadi != null) ...[
            const SizedBox(height: 18),
            FilledButton.icon(
              key: const Key('btn-catat-padi'),
              onPressed: widget.onCatatPadi,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
                minimumSize: const Size.fromHeight(54),
                elevation: 0,
              ),
              icon: const Icon(Icons.add_circle_rounded),
              label: const Text('Catat Padi Masuk'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _ringkasan(Map<String, dynamic> d) {
    final tipe = d['pelanggan_per_tipe'] is Map
        ? d['pelanggan_per_tipe'] as Map
        : const {};
    final buka = widget.onBukaTab;
    final totalPelanggan = _angka(d['total_pelanggan']);
    final totalKelas = _angka(d['total_kelas_padi']);
    final butuhPelanggan = totalPelanggan == 0;
    final butuhKelas = totalKelas == 0;

    final stokUpah = d['stok_upah_kg'] ?? d['stok'] ?? 0;
    final saldoTitip = d['saldo_titip_kg'] ?? d['saldo_beras_titip_kg'] ?? 0;
    final penjualanBulanIni =
        d['penjualan_bulan_ini_rp'] ?? d['penjualan_bulan_ini'] ?? 0;

    final pesanMaster = butuhPelanggan && butuhKelas
        ? 'Belum ada pelanggan dan kelas padi. Lengkapi data master agar '
            'padi masuk bisa dicatat.'
        : butuhPelanggan
        ? 'Belum ada pelanggan. Tambahkan petani atau pengepul sebelum '
            'mencatat padi masuk.'
        : 'Belum ada kelas padi. Tambahkan kelas di Pengaturan sebelum '
            'mencatat padi masuk.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _kartuPadi(d, buka),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _KartuAngka(
                icon: Icons.inventory_rounded,
                judul: 'Stok upah',
                nilai: '${_berat(stokUpah)} kg',
                latar: AppColors.mint,
                warna: AppColors.mintText,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _KartuAngka(
                icon: Icons.savings_rounded,
                judul: 'Saldo titip',
                nilai: '${_berat(saldoTitip)} kg',
                latar: AppColors.blueSoft,
                warna: AppColors.blue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _KartuAngka(
          icon: Icons.payments_rounded,
          judul: 'Penjualan bulan ini',
          nilai: _rupiah(penjualanBulanIni),
          rincian: 'Akumulasi penjualan ke pengepul periode berjalan',
          latar: AppColors.goldSoft,
          warna: AppColors.gold,
        ),
        const SizedBox(height: 12),
        if (butuhPelanggan || butuhKelas) ...[
          PeringatanCard(
            judul: 'Data master belum lengkap',
            pesan: pesanMaster,
            ikon: Icons.warning_amber_rounded,
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 14),
        const JudulBagian('Data master'),
        _KartuAngka(
          icon: Icons.groups_rounded,
          judul: 'Pelanggan',
          nilai: '${_angka(d['total_pelanggan'])}',
          rincian: '${_angka(tipe['petani'])} petani · '
              '${_angka(tipe['pengepul'])} pengepul · '
              '${_angka(tipe['milik_huller'])} milik huller',
          onTap: buka == null ? null : () => buka(TabOwner.pelanggan),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _KartuAngka(
                icon: Icons.category_rounded,
                judul: 'Kelas padi',
                nilai: '${_angka(d['total_kelas_padi'])}',
                latar: AppColors.goldSoft,
                warna: AppColors.gold,
                onTap: buka == null ? null : () => buka(TabOwner.pengaturan),
              ),
            ),
            if (Sesi.instance.owner) ...[
              const SizedBox(width: 12),
              Expanded(
                child: _KartuAngka(
                  icon: Icons.badge_rounded,
                  judul: 'Operator aktif',
                  nilai: '${_angka(d['operator_aktif'])}'
                      '/${_angka(d['total_operator'])}',
                  latar: AppColors.blueSoft,
                  warna: AppColors.blue,
                  onTap: buka == null ? null : () => buka(TabOwner.operator),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _kartuBagiHasil(Map<String, dynamic> d) {
    final stok = d['stok_upah'] is Map ? d['stok_upah'] as Map : const {};
    final owner = stok['upah_owner_kg'] ?? 0;
    final operator = stok['hak_operator_kg'] ?? 0;
    final totalStok = stok['total_kg'] ?? d['stok'] ?? 0;
    final saldo = d['saldo_titip_kg'] ?? 0;
    final rendemen = d['rendemen_rata_rata_persen'];

    return Column(
      children: [
        _KartuAngka(
          icon: Icons.savings_outlined,
          judul: 'Stok upah huller',
          nilai: formatKg(_desimal(totalStok)),
          rincian: 'Owner ${formatKg(_desimal(owner))} · '
              'Operator ${formatKg(_desimal(operator))}',
          // Halaman stok upah khusus owner; saldo bisa berubah lewat opname
          onTap: !Sesi.instance.owner
              ? null
              : () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const StokUpahPage()),
                  );
                  if (mounted) _muat();
                },
        ),
        const SizedBox(height: 10),
        _KartuAngka(
          icon: Icons.account_balance_wallet_outlined,
          judul: 'Saldo titip pelanggan',
          nilai: formatKg(_desimal(saldo)),
          rincian: 'Total beras milik pelanggan yang masih dititip',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => SaldoPelangganPage()),
          ),
        ),
        const SizedBox(height: 10),
        _KartuAngka(
          icon: Icons.percent_rounded,
          judul: 'Rata-rata rendemen',
          nilai: rendemen == null ? '-' : '${_berat(rendemen)}%',
          rincian: 'Dari seluruh transaksi yang sudah digiling',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => RendemenPerKelasPage()),
          ),
        ),
        const Divider(height: 26),
        _Pintasan(
          icon: Icons.calculate_outlined,
          label: 'Kalkulator bagi hasil',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => RincianBagiHasilPage()),
          ),
        ),
      ],
    );
  }

  Widget _grafikCard(List<Map<String, dynamic>> items) {
    double maxVal = 1;
    for (final m in items) {
      final masuk = _desimal(m['masuk']);
      final keluar = _desimal(m['keluar']);
      if (masuk > maxVal) maxVal = masuk;
      if (keluar > maxVal) maxVal = keluar;
    }

    return KartuApp(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Grafik padi masuk vs keluar',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              if (_data == null || !_data!.containsKey('grafik_bulanan'))
                const Text(
                  'Contoh',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 165,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: items.map((m) {
                final label = '${m['label'] ?? ''}';
                final masuk = _desimal(m['masuk']);
                final keluar = _desimal(m['keluar']);
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            width: 10,
                            height: (masuk / maxVal) * 115,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            width: 10,
                            height: (keluar / maxVal) * 115,
                            decoration: BoxDecoration(
                              color: AppColors.blue,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuPadi(Map<String, dynamic> d, ValueChanged<int>? buka) {
    final pm = d['padi_masuk'] is Map ? d['padi_masuk'] as Map : const {};
    final hariIni = pm['hari_ini'] is Map ? pm['hari_ini'] as Map : const {};
    final total = pm['total_berat_kg'] ??
        d['total_berat_basah_kg'] ??
        d['total_berat_kg'] ??
        0;
    final jumlah = _angka(pm['jumlah_transaksi'] ?? d['transaksi']);
    final jumlahHariIni = _angka(hariIni['jumlah_transaksi']);
    final beratHariIni = _berat(hariIni['total_berat_kg']);

    return _KartuAngka(
      icon: Icons.inventory_2_rounded,
      judul: 'Padi masuk',
      nilai: '$jumlah transaksi',
      rincian: '${_berat(total)} kg total · '
          '$jumlahHariIni hari ini ($beratHariIni kg)',
      latar: AppColors.goldSoft,
      warna: AppColors.gold,
      onTap: buka == null ? null : () => buka(TabOwner.padi),
    );
  }

  Widget _aksesCepat() {
    final buka = widget.onBukaTab;
    final item = <Widget>[
      if (buka != null)
        _Pintasan(
          icon: Icons.history_rounded,
          label: 'Riwayat padi masuk',
          onTap: () => buka(TabOwner.padi),
        ),
      if (buka != null)
        _Pintasan(
          icon: Icons.wb_sunny_rounded,
          label: 'Jadwal penjemuran',
          latar: AppColors.goldSoft,
          warna: AppColors.gold,
          onTap: () => buka(TabOwner.penjemuran),
        ),
      if (buka != null)
        _Pintasan(
          icon: Icons.person_add_alt_1_rounded,
          label: 'Tambah pelanggan',
          latar: AppColors.blueSoft,
          warna: AppColors.blue,
          onTap: () => buka(TabOwner.pelanggan),
        ),
      if (buka != null || widget.onBukaPengaturan != null)
        _Pintasan(
          icon: Icons.percent_rounded,
          label: 'Atur bagi hasil',
          latar: AppColors.goldSoft,
          warna: AppColors.gold,
          onTap: () => widget.onBukaPengaturan != null
              ? widget.onBukaPengaturan!()
              : buka!(TabOwner.pengaturan),
        ),
      if (widget.onBukaOperator != null)
        _Pintasan(
          icon: Icons.badge_outlined,
          label: 'Kelola operator',
          latar: AppColors.blueSoft,
          warna: AppColors.blue,
          onTap: widget.onBukaOperator!,
        ),
      _Pintasan(
        icon: Icons.assessment_outlined,
        label: 'Laporan',
        latar: AppColors.mint,
        warna: AppColors.mintText,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const LaporanPage()),
        ),
      ),
    ];

    if (item.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const JudulBagian('Akses cepat'),
        KartuApp(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < item.length; i++) ...[
                if (i > 0) const Divider(indent: 72),
                item[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _KartuAngka extends StatelessWidget {
  final IconData icon;
  final String judul;
  final String nilai;
  final String? rincian;
  final Color latar;
  final Color warna;
  final VoidCallback? onTap;

  const _KartuAngka({
    required this.icon,
    required this.judul,
    required this.nilai,
    this.rincian,
    this.latar = AppColors.mint,
    this.warna = AppColors.mintText,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final teksNilai = Text(nilai,
        style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: AppColors.textDark));
    final teksJudul = Text(judul,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted));

    if (rincian == null) {
      return KartuApp(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IkonKotak(icon, latar: latar, warna: warna, ukuran: 40),
                const Spacer(),
                if (onTap != null)
                  const Icon(Icons.arrow_outward_rounded,
                      size: 18, color: AppColors.textMuted),
              ],
            ),
            const SizedBox(height: 14),
            teksNilai,
            teksJudul,
          ],
        ),
      );
    }

    return KartuApp(
      onTap: onTap,
      child: Row(
        children: [
          IkonKotak(icon, latar: latar, warna: warna, ukuran: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                teksJudul,
                teksNilai,
                Text(rincian!,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
          if (onTap != null)
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

class _Pintasan extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color latar;
  final Color warna;
  final VoidCallback onTap;

  const _Pintasan({
    required this.icon,
    required this.label,
    required this.onTap,
    this.latar = AppColors.mint,
    this.warna = AppColors.mintText,
  });

  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: IkonKotak(icon, latar: latar, warna: warna, ukuran: 40),
        title: Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.w700, color: AppColors.textDark)),
        trailing: const Icon(Icons.chevron_right_rounded),
      );
}
