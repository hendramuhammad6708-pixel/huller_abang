import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../core/ui.dart';
import '../../pelanggan/widgets/format.dart';
import '../../penggilingan/models/padi_masuk.dart' show formatTanggal;
import '../models/stok_upah.dart';
import '../stok_upah_controller.dart';
import '../widgets/mutasi_stok_card.dart';
import 'stok_opname_page.dart';

/// Stok upah huller (khusus owner): saldo, riwayat mutasi, dan stok opname.
class StokUpahPage extends StatefulWidget {
  /// Bisa diganti saat test; bila null halaman membuat miliknya sendiri.
  final StokUpahController? controller;

  const StokUpahPage({super.key, this.controller});

  @override
  State<StokUpahPage> createState() => _StokUpahPageState();
}

class _StokUpahPageState extends State<StokUpahPage> {
  late final _c = widget.controller ?? StokUpahController();

  @override
  void initState() {
    super.initState();
    _c.muat();
  }

  @override
  void dispose() {
    if (widget.controller == null) _c.dispose();
    super.dispose();
  }

  Future<void> _bukaOpname() async {
    final pesan = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => StokOpnamePage(controller: _c, awal: _c.stok),
      ),
    );
    if (pesan != null && mounted) tampilkanPesan(context, pesan);
  }

  Future<void> _pilihRentang() async {
    final n = DateTime.now();
    final hasil = await showDateRangePicker(
      context: context,
      firstDate: DateTime(n.year - 5),
      lastDate: DateTime(n.year, n.month, n.day),
      initialDateRange: _c.rentang,
      helpText: 'Pilih rentang tanggal',
    );
    if (hasil != null) _c.pilihRentang(hasil);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _c,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('Stok Upah')),
      floatingActionButton: _c.saldo == null
          ? null
          : FloatingActionButton.extended(
              key: const Key('fab-opname'),
              onPressed: _bukaOpname,
              icon: const Icon(Icons.fact_check_outlined),
              label: const Text('Stok Opname'),
            ),
      body: LayoutBuilder(
        builder: (context, batas) => _isi(jarakSamping(batas.maxWidth)),
      ),
    ),
  );

  Widget _isi(double samping) {
    final items = _c.items;
    return RefreshIndicator(
      onRefresh: _c.muat,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(samping, 4, samping, 0),
            sliver: SliverList.list(
              children: [
                if (_c.galatSaldo != null) ...[
                  BannerGalat(_c.galatSaldo!, onUlangi: _c.muatSaldo),
                  const SizedBox(height: 16),
                ],
                _PanelSaldo(_c.saldo),
                const SizedBox(height: 22),
                const JudulBagian('Riwayat mutasi'),
                _filter(),
                const SizedBox(height: 8),
                if (_c.galatMutasi != null) ...[
                  const SizedBox(height: 4),
                  BannerGalat(_c.galatMutasi!, onUlangi: _c.muatMutasi),
                ],
              ],
            ),
          ),
          if (_c.memuat && items.isEmpty)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(samping, 8, samping, 96),
              sliver: SliverList.list(
                children: const [
                  SkeletonKartu(),
                  SizedBox(height: 10),
                  SkeletonKartu(),
                ],
              ),
            )
          else if (items.isEmpty && _c.galatMutasi == null)
            SliverToBoxAdapter(
              child: _c.adaFilter
                  ? const KeadaanKosong(
                      icon: Icons.filter_alt_off_rounded,
                      judul: 'Tidak ada mutasi',
                      pesan: 'Tidak ada mutasi stok untuk filter ini.',
                    )
                  : const KeadaanKosong(
                      icon: Icons.savings_outlined,
                      judul: 'Belum ada mutasi',
                      pesan:
                          'Stok upah bertambah otomatis setiap hasil giling '
                          'disimpan.',
                    ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(samping, 0, samping, 96),
              sliver: SliverList.builder(
                itemCount: items.length + (_c.adaLagi ? 1 : 0),
                itemBuilder: (_, i) =>
                    i == items.length ? _tombolMuatLagi() : _baris(items, i),
              ),
            ),
        ],
      ),
    );
  }

  Widget _filter() {
    final r = _c.rentang;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Semua stok'),
              selected: _c.stok == null,
              onSelected: (_) => _c.pilihStok(null),
            ),
            for (final j in JenisStok.values)
              ChoiceChip(
                key: Key('filter-${j.kunci}'),
                label: Text(j.label),
                selected: _c.stok == j,
                onSelected: (_) => _c.pilihStok(j),
              ),
            FilterChip(
              key: const Key('filter-opname'),
              label: const Text('Hanya opname'),
              selected: _c.hanyaOpname,
              onSelected: _c.pilihOpname,
            ),
            ChoiceChip(
              key: const Key('filter-tanggal'),
              avatar: Icon(
                Icons.date_range_rounded,
                size: 18,
                color: r == null ? AppColors.textMuted : Colors.white,
              ),
              label: Text(
                r == null
                    ? 'Pilih tanggal'
                    : '${formatTanggal(r.start)} – ${formatTanggal(r.end)}',
              ),
              selected: r != null,
              onSelected: (_) => _pilihRentang(),
            ),
          ],
        ),
        if (_c.adaFilter)
          TextButton.icon(
            key: const Key('filter-reset'),
            onPressed: _c.resetFilter,
            icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
            label: const Text('Hapus semua filter'),
          ),
      ],
    );
  }

  Widget _baris(List<MutasiStok> items, int i) {
    final m = items[i];
    final hariBaru =
        i == 0 || !DateUtils.isSameDay(items[i - 1].waktu, m.waktu);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hariBaru)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
            child: Text(
              _labelTanggal(m.waktu),
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
          ),
        MutasiStokCard(key: Key('mutasi-${m.id}'), mutasi: m),
        const SizedBox(height: 10),
      ],
    );
  }

  String _labelTanggal(DateTime t) {
    final n = DateTime.now();
    if (DateUtils.isSameDay(t, n)) return 'Hari ini';
    if (DateUtils.isSameDay(t, DateTime(n.year, n.month, n.day - 1))) {
      return 'Kemarin';
    }
    return formatTanggal(t);
  }

  Widget _tombolMuatLagi() => OutlinedButton(
    key: const Key('btn-muat-lagi'),
    onPressed: _c.memuatLagi ? null : _c.muatLagi,
    child: Text(_c.memuatLagi ? 'Memuat…' : 'Muat lebih banyak'),
  );
}

class _PanelSaldo extends StatelessWidget {
  final SaldoStok? saldo;

  const _PanelSaldo(this.saldo);

  @override
  Widget build(BuildContext context) {
    final s = saldo;
    return PanelHero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Total stok upah',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              s == null ? '–' : formatKg(s.totalKg),
              key: const Key('saldo-total'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final j in JenisStok.values) ...[
                if (j != JenisStok.values.first) const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        j.label,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12.5,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          s == null ? '–' : formatKg(s.untuk(j)),
                          key: Key('saldo-${j.kunci}'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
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
