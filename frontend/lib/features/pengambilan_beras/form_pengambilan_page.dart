import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_theme.dart';
import '../../core/ui.dart';
import '../pelanggan/widgets/format.dart';
import 'pengambilan_beras_controller.dart';
import 'pengambilan_beras_model.dart';
import 'pengambilan_beras_validator.dart';

class FormPengambilanPage extends StatefulWidget {
  const FormPengambilanPage({
    super.key,
    required this.pelanggan,
    required this.controller,
  });

  final PelangganSaldo pelanggan;
  final PengambilanBerasController controller;

  @override
  State<FormPengambilanPage> createState() => _FormPengambilanPageState();
}

class _FormPengambilanPageState extends State<FormPengambilanPage> {
  final _kunci = GlobalKey<FormState>();
  final _jumlah = TextEditingController();

  JenisPengambilan _jenis = JenisPengambilan.berkala;
  DateTime _tanggal = DateTime.now();
  bool _menyimpan = false;
  String? _galatJumlah; // pesan field dari server (422)
  String? _galatUmum; // pesan umum dari server

  PelangganSaldo get _p => widget.pelanggan;

  @override
  void dispose() {
    _jumlah.dispose();
    super.dispose();
  }

  void _gantiJenis(JenisPengambilan j) {
    setState(() {
      _jenis = j;
      _galatJumlah = null;
      _galatUmum = null;
      if (j == JenisPengambilan.sekaligus) {
        _jumlah.text = PengambilanBerasValidator.keInput(_p.saldoKg);
      } else {
        _jumlah.clear();
      }
    });
  }

  Future<void> _pilihTanggal() async {
    final sekarang = DateTime.now();
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(sekarang.year - 1),
      lastDate: sekarang,
    );
    if (hasil != null) setState(() => _tanggal = hasil);
  }

  Future<bool> _konfirmasi(double kg) async {
    final sisa = _p.saldoKg - kg;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.rice_bowl_rounded, size: 32),
        title: const Text('Catat pengambilan?', textAlign: TextAlign.center),
        content: Text(
          '${_p.nama} mengambil ${formatKg(kg)}.\n'
              'Sisa saldo menjadi ${formatKg(sisa < 0 ? 0 : sisa)}.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Ya, catat'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _simpan() async {
    setState(() {
      _galatJumlah = null;
      _galatUmum = null;
    });
    if (!_kunci.currentState!.validate()) return;

    final kg = PengambilanBerasValidator.ubahKeAngka(_jumlah.text)!;
    if (!await _konfirmasi(kg) || !mounted) return;

    setState(() => _menyimpan = true);
    try {
      final hasil = await widget.controller.catat(
        pelangganId: _p.id,
        jenis: _jenis,
        jumlahKg: kg,
        tanggal: _tanggal,
      );
      if (!mounted) return;
      Navigator.pop(context, hasil);
    } on PengambilanGagal catch (e) {
      if (!mounted) return;
      setState(() {
        _menyimpan = false;
        final f = e.errors['jumlah_kg'] ?? e.errors['jumlah'];
        if (f != null) {
          _galatJumlah = f;
        } else {
          _galatUmum = e.pesan;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final sekaligus = _jenis == JenisPengambilan.sekaligus;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catat Pengambilan',
            style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: lebarKontenMaks),
            child: Form(
              key: _kunci,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  _kartuSaldo(),
                  const SizedBox(height: 20),
                  if (_galatUmum != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(_galatUmum!,
                          style: const TextStyle(
                              color: AppColors.danger, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 16),
                  ],
                  const Text('Jenis pengambilan',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<JenisPengambilan>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: JenisPengambilan.sekaligus,
                          label: Text('Sekaligus'),
                          icon: Icon(Icons.done_all_rounded),
                        ),
                        ButtonSegment(
                          value: JenisPengambilan.berkala,
                          label: Text('Berkala'),
                          icon: Icon(Icons.timelapse_rounded),
                        ),
                      ],
                      selected: {_jenis},
                      onSelectionChanged: (s) => _gantiJenis(s.first),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    sekaligus
                        ? 'Seluruh saldo diambil sekaligus.'
                        : 'Ambil sebagian; sisa saldo tetap tersimpan.',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _jumlah,
                    readOnly: sekaligus,
                    keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9,]')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Jumlah diambil',
                      hintText: 'Contoh: 250 atau 250,5',
                      suffixText: 'kg',
                      helperText: 'Saldo tersedia ${formatKg(_p.saldoKg)}',
                      errorText: _galatJumlah,
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    validator: (v) =>
                        PengambilanBerasValidator.jumlah(v, _p.saldoKg),
                    onChanged: (_) {
                      if (_galatJumlah != null) {
                        setState(() => _galatJumlah = null);
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  AnimatedBuilder(
                    animation: _jumlah,
                    builder: (context, _) {
                      final n = PengambilanBerasValidator.ubahKeAngka(
                          _jumlah.text);
                      final valid = n != null && n > 0 && n <= _p.saldoKg;
                      if (!valid) return const SizedBox.shrink();
                      return Text(
                        'Sisa saldo setelah pengambilan: '
                            '${formatKg(_p.saldoKg - n)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.mintText),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text('Tanggal pengambilan',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _pilihTanggal,
                    icon: const Icon(Icons.calendar_today_rounded, size: 18),
                    label: Text(tanggalTampil(_tanggal)),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      alignment: Alignment.centerLeft,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: _menyimpan ? null : _simpan,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      minimumSize: const Size.fromHeight(54),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _menyimpan
                        ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                        : const Text('Simpan',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _kartuSaldo() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_p.nama,
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark)),
          const SizedBox(height: 2),
          Text(_p.keterangan,
              style: const TextStyle(color: AppColors.mintText)),
          const SizedBox(height: 14),
          const Text('Saldo beras tersedia',
              style: TextStyle(fontSize: 12, color: AppColors.mintText)),
          Text(formatKg(_p.saldoKg),
              style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary)),
        ],
      ),
    );
  }
}