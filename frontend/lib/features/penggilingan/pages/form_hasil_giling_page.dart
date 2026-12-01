import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/app_theme.dart';
import '../../../core/ui.dart';
import '../../pelanggan/widgets/format.dart';
import '../../pengaturan/pengaturan_controller.dart';
import '../hasil_giling.dart';
import '../models/padi_masuk.dart';
import '../padi_masuk_controller.dart';
import '../widgets/kartu_kalkulasi_giling.dart';

/// Form input hasil giling untuk transaksi berstatus Siap Giling.
/// Kartu kalkulasi di bawah isian dihitung ulang setiap kali berat diketik,
/// memakai persentase dari Pengaturan (rumus yang sama dengan server).
/// Menutup halaman dengan pesan sukses untuk ditampilkan di riwayat.
class FormHasilGilingPage extends StatefulWidget {
  final PadiMasuk padi;
  final PadiMasukController controller;
  final PengaturanController pengaturan;

  const FormHasilGilingPage({
    super.key,
    required this.padi,
    required this.controller,
    required this.pengaturan,
  });

  @override
  State<FormHasilGilingPage> createState() => _FormHasilGilingPageState();
}

class _FormHasilGilingPageState extends State<FormHasilGilingPage> {
  final _formKey = GlobalKey<FormState>();
  final _beras = TextEditingController();
  final _catatan = TextEditingController();

  late DateTime _tanggal = _hariIni();
  bool _sedangSimpan = false;
  String? _galatBeras;

  static DateTime _hariIni() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  PadiMasuk get _padi => widget.padi;

  @override
  void initState() {
    super.initState();
    // Persentase terbaru agar kalkulasi sama dengan yang dihitung server
    widget.pengaturan.muat(paksa: true);
    _beras.addListener(() => setState(() => _galatBeras = null));
  }

  @override
  void dispose() {
    _beras.dispose();
    _catatan.dispose();
    super.dispose();
  }

  /// Null selama isian belum valid, sehingga kartu menampilkan petunjuk.
  KalkulasiGiling? get _kalkulasi {
    final galat = HasilGilingValidator.beratBeras(
      _beras.text,
      beratKeringKg: _padi.beratKeringKg,
    );
    if (galat != null) return null;
    return KalkulasiGiling.hitung(
      berasBersihKg: HasilGilingValidator.parseBerat(_beras.text)!,
      beratKeringKg: _padi.beratKeringKg,
      persenUpah: widget.pengaturan.persenUpah,
      persenOperator: widget.pengaturan.persenOperator,
    );
  }

  Future<void> _pilihTanggal() async {
    final masuk = DateTime(
      _padi.tanggal.year,
      _padi.tanggal.month,
      _padi.tanggal.day,
    );
    final hariIni = _hariIni();
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tanggal.isBefore(masuk) ? masuk : _tanggal,
      firstDate: masuk.isAfter(hariIni) ? hariIni : masuk,
      lastDate: hariIni,
    );
    if (hasil != null) setState(() => _tanggal = hasil);
  }

  Future<void> _simpan() async {
    final id = _padi.id;
    if (id == null || _sedangSimpan) return;
    if (!_formKey.currentState!.validate()) return;

    final beras = HasilGilingValidator.parseBerat(_beras.text)!;
    final ok = await _konfirmasi(beras);
    if (ok != true || !mounted) return;

    setState(() => _sedangSimpan = true);
    try {
      await widget.controller.simpanHasilGiling(
        id,
        tanggal: _tanggal,
        berasBersihKg: beras,
        catatan: _catatan.text,
      );
      if (mounted) {
        Navigator.pop(
          context,
          'Hasil giling ${_padi.pelangganNama} (${formatKg(beras)}) disimpan',
        );
      }
    } on ApiJawaban catch (e) {
      if (!mounted) return;
      setState(() {
        _sedangSimpan = false;
        _galatBeras = e.errors['berat_beras_bersih_kg'];
      });
      tampilkanPesan(
        context,
        e.errors['berat_beras_bersih_kg'] ??
            e.errors['tanggal'] ??
            e.errors['padi_masuk'] ??
            e.errors.values.firstOrNull ??
            e.pesan,
        galat: true,
      );
    }
  }

  /// Saldo pelanggan langsung bertambah dan transaksi terkunci setelah
  /// disimpan, jadi ringkasan angka ditampilkan sekali lagi sebelum kirim.
  Future<bool?> _konfirmasi(double beras) {
    final k = _kalkulasi;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.fact_check_rounded,
          size: 32,
          color: AppColors.primary,
        ),
        title: const Text('Simpan hasil giling?', textAlign: TextAlign.center),
        content: Text(
          '${formatKg(beras)} beras bersih untuk ${_padi.pelangganNama}. '
          '${k == null ? '' : '${formatKg(k.bagi.saldoPelangganKg)} masuk saldo pelanggan. '}'
          'Setelah disimpan, transaksi menjadi Selesai Giling dan tidak bisa diubah.',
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
            key: const Key('btn-konfirmasi-giling'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.pengaturan,
    builder: (context, _) => _buildForm(context),
  );

  Widget _buildForm(BuildContext context) {
    final hariIni = _hariIni();
    final kemarin = hariIni.subtract(const Duration(days: 1));
    final tanggalLain = _tanggal != hariIni && _tanggal != kemarin;
    final bolehKemarin = !kemarin.isBefore(
      DateTime(_padi.tanggal.year, _padi.tanggal.month, _padi.tanggal.day),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Input Hasil Giling')),
      bottomNavigationBar: BilahAksiBawah(
        children: [
          TombolUtama(
            key: const Key('btn-simpan-giling'),
            label: 'Simpan Hasil Giling',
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
                  _InfoTransaksi(_padi),
                  const SizedBox(height: 22),
                  const JudulBagian('Hasil giling *'),
                  TextFormField(
                    key: const Key('field-beras-bersih'),
                    controller: _beras,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Berat beras bersih',
                      hintText: 'Contoh: 650,5',
                      prefixIcon: const Icon(Icons.rice_bowl_outlined),
                      errorText: _galatBeras,
                      suffixIcon: const Padding(
                        padding: EdgeInsets.only(right: 16),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            'kg',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                    validator: (v) => HasilGilingValidator.beratBeras(
                      v,
                      beratKeringKg: _padi.beratKeringKg,
                    ),
                  ),
                  const SizedBox(height: 14),
                  KartuKalkulasiGiling(kalkulasi: _kalkulasi),
                  const SizedBox(height: 22),
                  const JudulBagian('Tanggal giling *'),
                  FormField<DateTime>(
                    key: const Key('field-tanggal-giling'),
                    initialValue: _tanggal,
                    validator: (_) => HasilGilingValidator.tanggal(
                      _tanggal,
                      tanggalMasuk: _padi.tanggal,
                    ),
                    builder: (state) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              label: const Text('Hari ini'),
                              selected: _tanggal == hariIni,
                              onSelected: (_) =>
                                  setState(() => _tanggal = hariIni),
                            ),
                            if (bolehKemarin)
                              ChoiceChip(
                                label: const Text('Kemarin'),
                                selected: _tanggal == kemarin,
                                onSelected: (_) =>
                                    setState(() => _tanggal = kemarin),
                              ),
                            ChoiceChip(
                              avatar: Icon(
                                Icons.event_rounded,
                                size: 18,
                                color: tanggalLain
                                    ? Colors.white
                                    : AppColors.textMuted,
                              ),
                              label: Text(
                                tanggalLain
                                    ? formatTanggal(_tanggal)
                                    : 'Tanggal lain',
                              ),
                              selected: tanggalLain,
                              onSelected: (_) => _pilihTanggal(),
                            ),
                          ],
                        ),
                        if (state.errorText != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6, left: 12),
                            child: Text(
                              state.errorText!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.danger,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  TextFormField(
                    key: const Key('field-catatan-giling'),
                    controller: _catatan,
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)',
                      hintText: 'Mis. jumlah karung, kualitas beras',
                      prefixIcon: Icon(Icons.notes_rounded),
                      alignLabelWithHint: true,
                    ),
                    validator: HasilGilingValidator.catatan,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ringkasan transaksi yang sedang digiling: siapa, kelas, dan berat padi.
class _InfoTransaksi extends StatelessWidget {
  final PadiMasuk padi;

  const _InfoTransaksi(this.padi);

  @override
  Widget build(BuildContext context) {
    final kering = padi.beratKeringKg;
    return KartuApp(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IkonKotak(
                Icons.grain_rounded,
                latar: AppColors.goldSoft,
                warna: AppColors.aksen,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      padi.pelangganNama.isEmpty ? '-' : padi.pelangganNama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      '${padi.nomorTransaksi} · ${formatTanggal(padi.tanggal)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (padi.kelasNama.isNotEmpty)
                Lencana(
                  padi.kelasNama,
                  latar: AppColors.goldSoft,
                  warna: AppColors.gold,
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _Angka('Berat basah', formatKg(padi.beratKg))),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: AppColors.textMuted,
              ),
              Expanded(
                child: _Angka(
                  'Berat kering',
                  kering == null ? 'Belum ada' : formatKg(kering),
                  kunci: 'info-berat-kering',
                ),
              ),
              if (padi.persenSusut != null)
                Expanded(
                  child: _Angka('Susut', formatPersenSusut(padi.persenSusut!)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Angka extends StatelessWidget {
  final String label;
  final String nilai;
  final String? kunci;

  const _Angka(this.label, this.nilai, {this.kunci});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
      ),
      const SizedBox(height: 2),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          nilai,
          key: kunci == null ? null : Key(kunci!),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
      ),
    ],
  );
}
