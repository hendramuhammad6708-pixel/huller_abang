import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import 'models/stok_upah.dart';
import 'stok_upah_api.dart';

/// Saldo stok upah + riwayat mutasi berfilter, dan penyimpanan stok opname.
class StokUpahController extends ChangeNotifier {
  final StokUpahApi _api;

  StokUpahController({StokUpahApi? api}) : _api = api ?? StokUpahApi();

  SaldoStok? _saldo;
  String? _galatSaldo;
  List<MutasiStok> _items = [];
  int _total = 0;
  int _halaman = 1;
  bool _memuat = false;
  bool _memuatLagi = false;
  String? _galatMutasi;
  int _permintaan = 0;
  bool _dibuang = false;

  JenisStok? _stok;
  bool _hanyaOpname = false;
  DateTimeRange? _rentang;

  SaldoStok? get saldo => _saldo;
  String? get galatSaldo => _galatSaldo;
  List<MutasiStok> get items => List.unmodifiable(_items);
  bool get memuat => _memuat;
  bool get memuatLagi => _memuatLagi;
  String? get galatMutasi => _galatMutasi;
  JenisStok? get stok => _stok;
  bool get hanyaOpname => _hanyaOpname;
  DateTimeRange? get rentang => _rentang;
  bool get adaLagi => _items.length < _total;
  bool get adaFilter => _stok != null || _hanyaOpname || _rentang != null;

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  Future<void> muat() => Future.wait([muatSaldo(), muatMutasi()]);

  Future<void> muatSaldo() async {
    final jwb = await _api.saldo();
    final data = jwb.data;
    final stok = data is Map ? data['stok_upah'] : null;
    if (jwb.sukses && stok is Map<String, dynamic>) {
      _saldo = SaldoStok.dariApi(stok);
      _galatSaldo = null;
    } else {
      _galatSaldo = jwb.sukses ? 'Saldo stok upah tidak tersedia' : jwb.pesan;
    }
    _kabari();
  }

  Future<ApiJawaban> _ambil(int halaman) => _api.mutasi(
    stok: _stok,
    jenis: _hanyaOpname ? MutasiStok.jenisOpname : null,
    rentang: _rentang,
    halaman: halaman,
  );

  Future<void> muatMutasi() async {
    // Hanya respons permintaan terbaru yang dipakai (filter bisa berganti cepat)
    final saya = ++_permintaan;
    _memuat = true;
    _memuatLagi = false;
    _galatMutasi = null;
    _kabari();

    final jwb = await _ambil(1);
    if (saya != _permintaan) return;

    _items = [];
    _total = 0;
    _halaman = 1;
    _terima(jwb);
    _memuat = false;
    _kabari();
  }

  Future<void> muatLagi() async {
    if (_memuat || _memuatLagi || !adaLagi) return;
    final saya = _permintaan;
    _memuatLagi = true;
    _galatMutasi = null;
    _kabari();

    final jwb = await _ambil(_halaman + 1);
    if (saya != _permintaan) return;

    if (_terima(jwb)) _halaman++;
    _memuatLagi = false;
    _kabari();
  }

  bool _terima(ApiJawaban jwb) {
    final data = jwb.data;
    if (!jwb.sukses || data is! Map) {
      _galatMutasi = _pesanGalat(jwb);
      return false;
    }
    final baru = (data['items'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(MutasiStok.dariApi);
    // Cegah baris ganda bila ada mutasi baru yang menggeser halaman
    final sudah = _items.map((e) => e.id).toSet();
    _items = [..._items, ...baru.where((e) => !sudah.contains(e.id))];
    final meta = data['meta'];
    _total = meta is Map
        ? (meta['total'] as num?)?.toInt() ?? _items.length
        : _items.length;
    return true;
  }

  Future<void> pilihStok(JenisStok? stok) {
    _stok = stok;
    return muatMutasi();
  }

  Future<void> pilihOpname(bool hanyaOpname) {
    _hanyaOpname = hanyaOpname;
    return muatMutasi();
  }

  Future<void> pilihRentang(DateTimeRange? rentang) {
    _rentang = rentang;
    return muatMutasi();
  }

  Future<void> resetFilter() {
    _stok = null;
    _hanyaOpname = false;
    _rentang = null;
    return muatMutasi();
  }

  /// Simpan opname; lempar [ApiJawaban] bila ditolak server.
  Future<void> simpanOpname({
    required JenisStok stok,
    required double saldoSistemKg,
    required double stokFisikKg,
    String keterangan = '',
  }) async {
    final jwb = await _api.simpanOpname(
      stok: stok,
      saldoSistemKg: saldoSistemKg,
      stokFisikKg: stokFisikKg,
      keterangan: keterangan,
    );
    if (!jwb.sukses) {
      // Stok berubah selagi dihitung: tampilkan saldo terbaru di form
      if (jwb.status == 409) await muatSaldo();
      throw ApiJawaban(
        status: jwb.status,
        sukses: false,
        pesan: _pesanGalat(jwb),
        errors: jwb.errors,
      );
    }
    await muat();
  }

  static String _pesanGalat(ApiJawaban jwb) => jwb.status == 404
      ? 'Fitur ini belum tersedia di server. Perbarui backend terlebih dahulu.'
      : jwb.pesan;
}
