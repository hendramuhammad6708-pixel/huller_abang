import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/app_theme.dart';
import '../../core/konfirmasi_hapus.dart';
import '../../core/konfirmasi_pengaturan.dart';
import '../../core/ui.dart';
import '../pelanggan/widgets/format.dart';
import 'pengaturan_controller.dart';

class PengaturanPage extends StatefulWidget {
  final PengaturanController controller;

  const PengaturanPage({super.key, required this.controller});

  @override
  State<PengaturanPage> createState() => _PengaturanPageState();
}

class _PengaturanPageState extends State<PengaturanPage> {
  static const _contohKg = 825.0;

  final _formKey = GlobalKey<FormState>();
  late final _upah = TextEditingController(
    text: formatPersen(widget.controller.persenUpah),
  );
  late final _operator = TextEditingController(
    text: formatPersen(widget.controller.persenOperator),
  );
  BagiHasil? _previewHasil;
  int _hitungVersi = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.muat().then((_) {
      if (mounted) {
        _upah.text = formatPersen(widget.controller.persenUpah);
        _operator.text = formatPersen(widget.controller.persenOperator);
      }
      _hitungPreview();
    });
  }

  Future<void> _hitungPreview() async {
    final u = parsePersen(_upah.text);
    final o = parsePersen(_operator.text);
    if (u == null || o == null || u < 0 || u > 100 || o < 0 || o > 100) {
      _previewHasil = null;
      if (mounted) setState(() {});
      return;
    }

    final versi = ++_hitungVersi;
    try {
      final hasil = await widget.controller.hitungBagiHasil(
        _contohKg,
        persenUpah: u,
        persenHakOperator: o,
      );
      if (!mounted || versi != _hitungVersi) return;
      setState(() => _previewHasil = hasil);
    } on ApiJawaban catch (_) {
      if (!mounted || versi != _hitungVersi) return;
      setState(() => _previewHasil = BagiHasil.hitung(_contohKg, u, o));
    } catch (_) {
      if (!mounted || versi != _hitungVersi) return;
      setState(() => _previewHasil = BagiHasil.hitung(_contohKg, u, o));
    }
  }

  @override
  void dispose() {
    _upah.dispose();
    _operator.dispose();
    super.dispose();
  }

  void _snack(String pesan) => tampilkanPesan(context, pesan);

  void _snackGalat(String pesan) => tampilkanPesan(context, pesan, galat: true);

  Future<void> _simpanPersen() async {
    if (!_formKey.currentState!.validate()) return;
    final upah = parsePersen(_upah.text)!;
    final operator = parsePersen(_operator.text)!;
    final ok = await konfirmasiSimpanPengaturan(context);
    if (!ok || !mounted) return;
    try {
      await widget.controller.simpanPersentase(upah, operator);
      if (!mounted) return;
      FocusScope.of(context).unfocus();
      _hitungPreview();
      _snack('Pengaturan persentase disimpan');
    } on ApiJawaban catch (e) {
      if (mounted) _snackGalat(e.pesan);
    }
  }

  Future<void> _formKelas([KelasBeras? kelas]) async {
    final isian = await showDialog<(String, List<String>)>(
      context: context,
      builder: (_) => _KelasDialog(controller: widget.controller, kelas: kelas),
    );
    if (isian == null || !mounted) return;
    final (nama, jenis) = isian;
    try {
      if (kelas == null) {
        await widget.controller.tambahKelas(nama, jenis);
        if (mounted) _snack('Kelas "$nama" ditambahkan');
      } else {
        await widget.controller.ubahKelas(kelas.id, nama, jenis);
        if (mounted) _snack('Kelas "$nama" disimpan');
      }
    } on ApiJawaban catch (e) {
      if (mounted) _snackGalat(e.pesan);
    }
  }

  Future<void> _hapusKelas(KelasBeras k) async {
    final ok = await konfirmasiHapus(
      context,
      judul: 'Hapus kelas beras?',
      pesan: 'Kelas "${k.nama}" akan dihapus dari daftar.',
    );
    if (!ok || !mounted) return;
    try {
      await widget.controller.hapusKelas(k.id);
      if (mounted) _snack('Kelas "${k.nama}" dihapus');
    } on ApiJawaban catch (e) {
      if (mounted) _snackGalat(e.pesan);
    }
  }

  InputDecoration _dekor(String label, String hint) => InputDecoration(
    labelText: label,
    helperText: hint,
    suffixText: '%',
    fillColor: AppColors.background,
  );

  Widget _kartu({
    required IconData icon,
    required String judul,
    required String keterangan,
    required Widget child,
    Widget? trailing,
  }) => KartuApp(
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IkonKotak(icon, ukuran: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  Text(
                    keterangan,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 18),
        child,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            LebarKonten(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _kartu(
                    icon: Icons.percent_rounded,
                    judul: 'Bagi Hasil Penggilingan',
                    keterangan: 'Potongan upah dari setiap penggilingan',
                    child: _formPersen(),
                  ),
                  const SizedBox(height: 16),
                  _kartu(
                    icon: Icons.category_rounded,
                    judul: 'Kelas / Jenis Beras',
                    keterangan: 'Dipilih saat mencatat padi masuk',
                    trailing: FilledButton.tonalIcon(
                      key: const Key('btn-tambah-kelas'),
                      onPressed: _formKelas,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.mint,
                        foregroundColor: AppColors.primary,
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Tambah'),
                    ),
                    child: _daftarKelas(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _formPersen() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            key: const Key('field-upah'),
            controller: _upah,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _hitungPreview(),
            decoration: _dekor('Upah huller', 'Dari beras bersih'),
            validator: (v) => validatorPersen(v, 'Upah huller'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('field-operator'),
            controller: _operator,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _hitungPreview(),
            decoration: _dekor('Hak operator', 'Dari upah huller'),
            validator: (v) => validatorPersen(v, 'Hak operator'),
          ),
          const SizedBox(height: 16),
          _preview(),
          const SizedBox(height: 16),
          TombolUtama(
            key: const Key('btn-simpan-persen'),
            onPressed: _simpanPersen,
            icon: Icons.check_rounded,
            label: 'Simpan Persentase',
          ),
        ],
      ),
    );
  }

  /// Pratinjau langsung dari angka yang sedang diketik.
  Widget _preview() {
    final u = parsePersen(_upah.text);
    final o = parsePersen(_operator.text);
    final valid =
        u != null && o != null && u >= 0 && u <= 100 && o >= 0 && o <= 100;
    final h = valid
        ? (_previewHasil ?? BagiHasil.hitung(_contohKg, u, o))
        : null;

    Widget baris(String label, String nilai, {bool tebal = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ),
          Text(
            nilai,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: tebal ? FontWeight.w800 : FontWeight.w600,
              color: tebal ? AppColors.mintText : AppColors.textDark,
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.mint.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Contoh dari ${formatKg(_contohKg)} beras bersih',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 6),
          if (h == null)
            const Text(
              'Isi persentase dengan benar untuk melihat contoh',
              style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
            )
          else ...[
            baris('Upah huller', formatKg(h.upahKg)),
            baris('  • Bagian operator', formatKg(h.operatorKg)),
            baris('  • Milik huller', formatKg(h.hullerKg)),
            const Divider(height: 14),
            baris(
              'Masuk saldo pelanggan',
              formatKg(h.saldoPelangganKg),
              tebal: true,
            ),
          ],
        ],
      ),
    );
  }

  Widget _daftarKelas() {
    final kelas = widget.controller.kelas;
    if (kelas.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Belum ada kelas beras. Tekan "Tambah" untuk membuat.',
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }
    // Daftar kelas dalam satu wadah bergaris, dipisah garis tipis
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.sedang),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < kelas.length; i++) ...[
            if (i > 0) const Divider(),
            _barisKelas(kelas[i]),
          ],
        ],
      ),
    );
  }

  Widget _barisKelas(KelasBeras k) => Padding(
    key: Key('kelas-${k.id}'),
    padding: const EdgeInsets.only(left: 14),
    child: Row(
      children: [
        const Icon(Icons.circle, size: 8, color: AppColors.primaryLight),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                k.nama,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
              Text(
                k.jenis.isEmpty ? 'Belum ada jenis beras' : k.jenis.join(', '),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Ubah ${k.nama}',
          onPressed: () => _formKelas(k),
          icon: const Icon(Icons.edit_outlined, size: 20),
        ),
        IconButton(
          tooltip: 'Hapus ${k.nama}',
          onPressed: () => _hapusKelas(k),
          icon: const Icon(
            Icons.delete_outline_rounded,
            size: 20,
            color: AppColors.danger,
          ),
        ),
      ],
    ),
  );
}

class _KelasDialog extends StatefulWidget {
  final PengaturanController controller;
  final KelasBeras? kelas;

  const _KelasDialog({required this.controller, this.kelas});

  @override
  State<_KelasDialog> createState() => _KelasDialogState();
}

class _KelasDialogState extends State<_KelasDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: widget.kelas?.nama);
  final _jenisBaru = TextEditingController();
  late final _jenis = <String>[...?widget.kelas?.jenis];
  String? _galatJenis;

  /// Pindahkan isi kotak jenis ke daftar; false bila tidak valid.
  bool _tambahJenis() {
    final s = _jenisBaru.text.trim();
    if (s.isEmpty) return true;
    final dobel = _jenis.any((j) => j.toLowerCase() == s.toLowerCase());
    setState(() {
      _galatJenis = dobel ? 'Jenis ini sudah ada' : null;
      if (!dobel) {
        _jenis.add(s);
        _jenisBaru.clear();
      }
    });
    return !dobel;
  }

  @override
  void dispose() {
    _jenisBaru.dispose();
    _nama.dispose();
    super.dispose();
  }

  String? _validasi(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Nama kelas wajib diisi';
    // Cek dobel di daftar yang sudah dimuat (backend juga menolak nama dobel)
    final dobel = widget.controller.kelas.any(
      (k) =>
          k.id != widget.kelas?.id && k.nama.toLowerCase() == s.toLowerCase(),
    );
    if (dobel) return 'Kelas ini sudah ada';
    return null;
  }

  void _simpan() {
    // Jenis yang sudah diketik tapi belum ditekan "+" ikut disimpan
    if (_tambahJenis() && _formKey.currentState!.validate()) {
      Navigator.pop(context, (_nama.text.trim(), _jenis));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.kelas == null ? 'Kelas Beras Baru' : 'Ubah Kelas Beras',
      ),
      content: SizedBox(
        width: 340,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('field-kelas'),
                controller: _nama,
                autofocus: widget.kelas == null,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama kelas',
                  hintText: 'Contoh: Kelas 1',
                ),
                validator: _validasi,
                onFieldSubmitted: (_) => _simpan(),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('field-jenis'),
                controller: _jenisBaru,
                maxLength: 50,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Jenis beras',
                  hintText: 'Contoh: IR 42',
                  errorText: _galatJenis,
                  counterText: '',
                  suffixIcon: IconButton(
                    key: const Key('btn-tambah-jenis'),
                    tooltip: 'Tambah jenis beras',
                    onPressed: _tambahJenis,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                ),
                onSubmitted: (_) => _tambahJenis(),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final j in _jenis)
                    InputChip(
                      label: Text(j),
                      onDeleted: () => setState(() => _jenis.remove(j)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('btn-simpan-kelas'),
          onPressed: _simpan,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
