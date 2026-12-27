import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/ui.dart';
import '../pelanggan/widgets/format.dart';
import 'form_pengambilan_page.dart';
import 'pengambilan_beras_controller.dart';
import 'pengambilan_beras_model.dart';


class PengambilanBerasPage extends StatefulWidget {
  const PengambilanBerasPage({super.key, this.controller});


  final PengambilanBerasController? controller;

  @override
  State<PengambilanBerasPage> createState() => _PengambilanBerasPageState();
}

class _PengambilanBerasPageState extends State<PengambilanBerasPage> {
  late final PengambilanBerasController _c;
  late final bool _punyaSendiri;

  @override
  void initState() {
    super.initState();
    _punyaSendiri = widget.controller == null;
    _c = widget.controller ?? PengambilanBerasController();
    _c.muat();
  }

  @override
  void dispose() {
    if (_punyaSendiri) _c.dispose();
    super.dispose();
  }

  Future<void> _buka(PelangganSaldo p) async {
    final hasil = await Navigator.of(context).push<HasilPengambilan>(
      MaterialPageRoute(
        builder: (_) => FormPengambilanPage(pelanggan: p, controller: _c),
      ),
    );
    if (hasil == null || !mounted) return;
    tampilkanPesan(
      context,
      'Tercatat ${formatKg(hasil.diambilKg)} untuk ${p.nama}. '
          'Sisa saldo ${formatKg(hasil.sisaSaldoKg)}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _c,
          builder: (context, _) {
            return RefreshIndicator(
              onRefresh: _c.muat,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  const Text(
                    'Pengambilan Beras',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text('Pelanggan yang belum mengambil beras',
                      style: TextStyle(color: AppColors.textMuted)),
                  const SizedBox(height: 16),
                  if (_c.galat == null && _c.semua.isNotEmpty) ...[
                    _ringkasan(),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    onChanged: _c.cari,
                    decoration: InputDecoration(
                      hintText: 'Cari nama pelanggan',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._isi(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _ringkasan() {
    Widget kotak(String judul, String nilai) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.mint,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(judul,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.mintText)),
            const SizedBox(height: 4),
            Text(nilai,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark)),
          ],
        ),
      ),
    );
    return Row(children: [
      kotak('Belum mengambil', '${_c.semua.length} pelanggan'),
      const SizedBox(width: 12),
      kotak('Total saldo beras', formatKg(_c.totalSaldoKg)),
    ]);
  }

  List<Widget> _isi() {
    if (_c.memuat && _c.semua.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_c.galat != null && _c.semua.isEmpty) {
      return [
        _pesanKosong(
          ikon: Icons.cloud_off_rounded,
          judul: 'Gagal memuat data',
          isi: _c.galat!,
          aksi: FilledButton(
            onPressed: _c.muat,
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Coba Lagi'),
          ),
        ),
      ];
    }
    if (_c.items.isEmpty) {
      final mencari = _c.kataKunci.trim().isNotEmpty;
      return [
        _pesanKosong(
          ikon: mencari ? Icons.search_off_rounded : Icons.check_circle_outline,
          judul: mencari ? 'Tidak ditemukan' : 'Semua beras sudah diambil',
          isi: mencari
              ? 'Tidak ada pelanggan bernama "${_c.kataKunci.trim()}".'
              : 'Tidak ada pelanggan yang masih punya saldo beras.',
        ),
      ];
    }
    return [for (final p in _c.items) _kartu(p)];
  }

  Widget _pesanKosong({
    required IconData ikon,
    required String judul,
    required String isi,
    Widget? aksi,
  }) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(ikon, size: 44, color: AppColors.mintText),
          const SizedBox(height: 12),
          Text(judul,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark)),
          const SizedBox(height: 6),
          Text(isi,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted)),
          if (aksi != null) ...[const SizedBox(height: 16), aksi],
        ],
      ),
    );
  }

  Widget _kartu(PelangganSaldo p) {
    final inisial = p.nama.isEmpty ? '?' : p.nama.characters.first.toUpperCase();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _buka(p),
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.mint,
                  child: Text(inisial,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.mintText)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark)),
                      Text(p.keterangan,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(formatKg(p.saldoKg),
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary)),
                    const Text('saldo',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textMuted)),
                  ],
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}