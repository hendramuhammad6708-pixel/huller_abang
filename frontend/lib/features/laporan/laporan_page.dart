import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/sesi.dart';
import '../../core/ui.dart';
import '../../core/unduh_berkas.dart';
import 'ekspor_laporan.dart';

/// Halaman laporan owner: harian, bulanan, per pelanggan, saldo beras,
/// produksi, hak operator, keuangan; dengan ekspor PDF dan Excel.
class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  String _jenis = 'harian';
  DateTime _dari = DateTime.now().subtract(const Duration(days: 6));
  DateTime _sampai = DateTime.now();

  bool _memuat = true;
  String? _galat;
  Map<String, dynamic>? _data;
  bool _mengunduh = false;

  static const _opsiJenis = [
    ('harian', 'Harian'),
    ('bulanan', 'Bulanan'),
    ('pelanggan', 'Per Pelanggan'),
    ('saldo_beras', 'Saldo Beras'),
    ('produksi', 'Produksi'),
    ('hak-operator', 'Hak Operator'),
    ('keuangan', 'Keuangan'),
  ];

  @override
  void initState() {
    super.initState();
    _muat();
  }

  String _fmtQueryDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });

    try {
      final path =
          '/laporan/$_jenis?dari=${_fmtQueryDate(_dari)}&sampai=${_fmtQueryDate(_sampai)}';
      final jwb = await Sesi.instance.api.get(path);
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
        _galat = 'Gagal memuat laporan. Menampilkan data contoh.';
      });
    }
  }

  Future<void> _pilihTanggal({required bool awal}) async {
    final init = awal ? _dari : _sampai;
    final picked = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(2030, 12, 31),
    );
    if (picked == null) return;

    setState(() {
      if (awal) {
        _dari = picked;
        if (_sampai.isBefore(_dari)) _sampai = _dari;
      } else {
        _sampai = picked;
        if (_dari.isAfter(_sampai)) _dari = _sampai;
      }
    });
    _muat();
  }

  double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

  String _satuan() => _data?['satuan'] == 'Rp' ? 'Rp' : 'kg';

  String _nilai(dynamic v) {
    final satuan = _satuan();
    return satuan == 'Rp' ? 'Rp ${angkaLaporan(v)}' : '${angkaLaporan(v)} kg';
  }

  List<Map<String, dynamic>> _baris() {
    final rows = _data?['items'] ?? _data?['data'];
    if (rows is List && rows.isNotEmpty) {
      return rows.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }

    switch (_jenis) {
      case 'bulanan':
        return const [
          {'label': 'Okt 2026', 'masuk': 14900, 'keluar': 12400, 'saldo': 2500},
          {'label': 'Nov 2026', 'masuk': 16200, 'keluar': 13700, 'saldo': 5000},
          {'label': 'Des 2026', 'masuk': 18400, 'keluar': 15100, 'saldo': 8300},
        ];
      case 'pelanggan':
        return const [
          {'label': 'Pak Ahmad (Petani)', 'masuk': 3200, 'keluar': 2100, 'saldo': 1100},
          {'label': 'UD Tani Makmur', 'masuk': 5400, 'keluar': 4800, 'saldo': 600},
          {'label': 'Bu Sari (Petani)', 'masuk': 1850, 'keluar': 1200, 'saldo': 650},
        ];
      case 'saldo_beras':
        return const [
          {'label': 'Titip Petani', 'masuk': 9200, 'keluar': 4100, 'saldo': 5100},
          {'label': 'Stok Upah Huller', 'masuk': 1450, 'keluar': 620, 'saldo': 830},
        ];
      case 'produksi':
        return const [
          {'label': 'Premium', 'masuk': 500, 'keluar': 300, 'saldo': 400},
        ];
      case 'hak-operator':
        return const [
          {'label': 'Operator Satu', 'masuk': 0.75, 'keluar': 0, 'saldo': 0.75},
        ];
      case 'keuangan':
        return const [
          {'label': '12 Des 2026', 'masuk': 800000, 'keluar': 0, 'saldo': 800000},
        ];
      default:
        return const [
          {'label': 'Hari ini', 'masuk': 2400, 'keluar': 1850, 'saldo': 550},
          {'label': 'Kemarin', 'masuk': 3100, 'keluar': 2600, 'saldo': 500},
        ];
    }
  }

  Map<String, dynamic> _ringkasan(List<Map<String, dynamic>> baris) {
    final asli = _data?['ringkasan'];
    if (asli is Map && asli.isNotEmpty) {
      return Map<String, dynamic>.from(asli);
    }
    return {
      'total_masuk': baris.fold<double>(0, (a, r) => a + _num(r['masuk'])),
      'total_keluar': baris.fold<double>(0, (a, r) => a + _num(r['keluar'])),
      'total_saldo': baris.fold<double>(0, (a, r) => a + _num(r['saldo'])),
    };
  }

  Future<void> _unduh({required bool pdf}) async {
    if (_mengunduh) return;
    setState(() => _mengunduh = true);

    try {
      final baris = _baris();
      final satuan = _satuan();
      final judul = petaJudulLaporan[_jenis] ?? 'Laporan';
      final periode = '${_fmtQueryDate(_dari)} s/d ${_fmtQueryDate(_sampai)}';
      final namaBerkas = 'laporan_${_jenis}_${_fmtQueryDate(_dari)}_${_fmtQueryDate(_sampai)}';

      final Uint8List bytes;
      final String mime;
      final String ekstensi;
      if (pdf) {
        bytes = await bangunPdfLaporan(
          judul: judul,
          periode: periode,
          satuan: satuan,
          baris: baris,
          ringkasan: _ringkasan(baris),
        );
        mime = 'application/pdf';
        ekstensi = 'pdf';
      } else {
        bytes = bangunXlsxLaporan(
          judul: judul,
          periode: periode,
          satuan: satuan,
          baris: baris,
        );
        mime = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
        ekstensi = 'xlsx';
      }

      if (!mounted) return;
      final berhasil = await unduhBerkas(
        bytes: bytes,
        fileName: '$namaBerkas.$ekstensi',
        mimeType: mime,
      );
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            berhasil
                ? '$judul diunduh sebagai ${ekstensi.toUpperCase()}'
                : 'Unduh berkas hanya tersedia di browser',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuat berkas ekspor: $e')),
      );
    } finally {
      if (mounted) setState(() => _mengunduh = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _baris();
    final totalMasuk = rows.fold<double>(0, (a, r) => a + _num(r['masuk']));
    final totalKeluar = rows.fold<double>(0, (a, r) => a + _num(r['keluar']));
    final totalSaldo = rows.fold<double>(0, (a, r) => a + _num(r['saldo']));

    return Scaffold(
      appBar: AppBar(title: const Text('Laporan')),
      body: RefreshIndicator(
        onRefresh: _muat,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            LebarKonten(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _opsiJenis.map((opt) {
                      final aktif = _jenis == opt.$1;
                      return ChoiceChip(
                        label: Text(opt.$2),
                        selected: aktif,
                        onSelected: (_) {
                          setState(() => _jenis = opt.$1);
                          _muat();
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pilihTanggal(awal: true),
                          icon: const Icon(Icons.date_range_rounded, size: 18),
                          label: Text('Dari: ${_fmtQueryDate(_dari)}'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pilihTanggal(awal: false),
                          icon: const Icon(Icons.event_rounded, size: 18),
                          label: Text('Sampai: ${_fmtQueryDate(_sampai)}'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _mengunduh ? null : () => _unduh(pdf: true),
                          icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                          label: const Text('Unduh PDF'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: _mengunduh ? null : () => _unduh(pdf: false),
                          icon: const Icon(Icons.table_view_rounded, size: 18),
                          label: const Text('Unduh Excel'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_memuat)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 36),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else ...[
                    if (_galat != null) ...[
                      BannerGalat(_galat!, onUlangi: _muat),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      children: [
                        Expanded(child: _RingkasBox(label: 'Masuk', nilai: _nilai(totalMasuk))),
                        const SizedBox(width: 8),
                        Expanded(child: _RingkasBox(label: 'Keluar', nilai: _nilai(totalKeluar))),
                        const SizedBox(width: 8),
                        Expanded(child: _RingkasBox(label: 'Saldo', nilai: _nilai(totalSaldo))),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const JudulBagian('Rincian'),
                    KartuApp(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        children: [
                          for (var i = 0; i < rows.length; i++) ...[
                            if (i > 0) const Divider(indent: 16, endIndent: 16),
                            ListTile(
                              title: Text(
                                '${rows[i]['label'] ?? '-'}',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                'Masuk ${_nilai(rows[i]['masuk'])} · Keluar ${_nilai(rows[i]['keluar'])}',
                              ),
                              trailing: Text(
                                _nilai(rows[i]['saldo']),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingkasBox extends StatelessWidget {
  final String label;
  final String nilai;

  const _RingkasBox({required this.label, required this.nilai});

  @override
  Widget build(BuildContext context) {
    return KartuApp(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 4),
          Text(
            nilai,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}
