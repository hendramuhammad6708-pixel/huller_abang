import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/app_theme.dart';
import '../../../core/ui.dart';
import '../../pelanggan/widgets/format.dart';
import '../models/stok_upah.dart';
import '../opname_validator.dart';
import '../stok_upah_controller.dart';
import '../widgets/mutasi_stok_card.dart' show formatPerubahan;

/// Form stok opname: cocokkan stok fisik di gudang dengan catatan sistem.
/// Selisihnya dicatat server sebagai mutasi. Hanya dibuka setelah saldo
/// berhasil dimuat; menutup halaman dengan pesan sukses.
class StokOpnamePage extends StatefulWidget {
  final StokUpahController controller;
  final JenisStok? awal;

  const StokOpnamePage({super.key, required this.controller, this.awal});

  @override
  State<StokOpnamePage> createState() => _StokOpnamePageState();
}

class _StokOpnamePageState extends State<StokOpnamePage> {
  final _formKey = GlobalKey<FormState>();
  final _fisik = TextEditingController();
  final _keterangan = TextEditingController();
  late JenisStok _stok = widget.awal ?? JenisStok.owner;
  bool _sedangSimpan = false;

  double get _sistem => widget.controller.saldo!.untuk(_stok);

  /// Null selama isian stok fisik belum valid.
  double? get _selisih {
    final fisik = OpnameValidator.parseKg(_fisik.text);
    return fisik == null ? null : bulat2(fisik - _sistem);
  }

  @override
  void dispose() {
    _fisik.dispose();
    _keterangan.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_sedangSimpan || !_formKey.currentState!.validate()) return;
    final stok = _stok;
    final sistem = _sistem;
    final fisik = OpnameValidator.parseKg(_fisik.text)!;
    if (!await _konfirmasi(sistem, fisik) || !mounted) return;

    setState(() => _sedangSimpan = true);
    try {
      await widget.controller.simpanOpname(
        stok: stok,
        saldoSistemKg: sistem,
        stokFisikKg: fisik,
        keterangan: _keterangan.text,
      );
      if (mounted) {
        Navigator.pop(context, 'Opname ${stok.label.toLowerCase()} disimpan');
      }
    } on ApiJawaban catch (e) {
      if (!mounted) return;
      setState(() => _sedangSimpan = false);
      tampilkanPesan(
        context,
        e.errors.values.firstOrNull ?? e.pesan,
        galat: true,
      );
    }
  }

  Future<bool> _konfirmasi(double sistem, double fisik) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.fact_check_outlined,
          size: 32,
          color: AppColors.primary,
        ),
        title: const Text('Simpan stok opname?', textAlign: TextAlign.center),
        content: Text(
          '${_stok.label} di sistem diubah dari ${formatKg(sistem)} '
          'menjadi ${formatKg(fisik)}.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textMuted, height: 1.4),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Periksa lagi'),
          ),
          FilledButton(
            key: const Key('btn-konfirmasi-opname'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('Stok Opname')),
      bottomNavigationBar: BilahAksiBawah(
        children: [
          TombolUtama(
            key: const Key('btn-simpan-opname'),
            label: 'Simpan Opname',
            icon: Icons.check_rounded,
            memuat: _sedangSimpan,
            onPressed: _simpan,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            LebarKonten(
              maks: 640,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const JudulBagian('Stok yang dihitung'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final j in JenisStok.values)
                        ChoiceChip(
                          key: Key('opname-${j.kunci}'),
                          label: Text(j.label),
                          selected: _stok == j,
                          onSelected: _sedangSimpan
                              ? null
                              : (_) => setState(() => _stok = j),
                        ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const JudulBagian('Hasil hitung fisik *'),
                  TextFormField(
                    key: const Key('field-stok-fisik'),
                    controller: _fisik,
                    onChanged: (_) => setState(() {}),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Stok fisik (kg)',
                      hintText: 'Contoh: 1250,5',
                      prefixIcon: Icon(Icons.scale_outlined),
                    ),
                    validator: OpnameValidator.stokFisik,
                  ),
                  const SizedBox(height: 14),
                  _KartuSelisih(sistemKg: _sistem, selisihKg: _selisih),
                  const SizedBox(height: 22),
                  TextFormField(
                    key: const Key('field-keterangan'),
                    controller: _keterangan,
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Keterangan',
                      helperText: 'Wajib diisi bila ada selisih',
                      hintText: 'Mis. karung bocor, salah timbang',
                      prefixIcon: Icon(Icons.notes_rounded),
                    ),
                    validator: (v) => OpnameValidator.keterangan(
                      v,
                      adaSelisih: (_selisih ?? 0) != 0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Perbandingan sistem vs fisik, diperbarui saat stok fisik diketik.
class _KartuSelisih extends StatelessWidget {
  final double sistemKg;
  final double? selisihKg;

  const _KartuSelisih({required this.sistemKg, required this.selisihKg});

  @override
  Widget build(BuildContext context) {
    final s = selisihKg;
    final (warna, teks) = switch (s) {
      null => (AppColors.textMuted, 'Isi stok fisik untuk melihat selisih.'),
      0 => (AppColors.primary, 'Stok fisik cocok dengan sistem.'),
      > 0 => (AppColors.gold, 'Stok fisik lebih banyak dari sistem.'),
      _ => (AppColors.danger, 'Stok fisik kurang dari sistem.'),
    };

    Widget baris(String label, String nilai, String kunci, Color w) => Row(
      children: [
        Expanded(child: Text(label)),
        Text(
          nilai,
          key: Key(kunci),
          style: TextStyle(fontWeight: FontWeight.w800, color: w),
        ),
      ],
    );

    return KartuApp(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          baris(
            'Stok di sistem',
            formatKg(sistemKg),
            'opname-sistem',
            AppColors.textDark,
          ),
          const Divider(height: 22),
          baris(
            'Selisih',
            s == null ? '–' : formatPerubahan(s),
            'opname-selisih',
            warna,
          ),
          const SizedBox(height: 8),
          Text(teks, style: TextStyle(fontSize: 12.5, color: warna)),
        ],
      ),
    );
  }
}
