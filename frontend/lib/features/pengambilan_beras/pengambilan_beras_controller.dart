import 'package:flutter/foundation.dart';

import '../../core/sesi.dart';
import 'pengambilan_beras_model.dart';
import 'pengambilan_beras_repository.dart';


class PengambilanBerasController extends ChangeNotifier {
  PengambilanBerasController([PengambilanBerasRepository? repo])
      : _repo = repo ?? buatRepository();

  final PengambilanBerasRepository _repo;

  List<PelangganSaldo> _semua = [];
  bool _memuat = false;
  bool _hidup = true;
  String? _galat;
  String _kataKunci = '';

  List<PelangganSaldo> get semua => List.unmodifiable(_semua);
  bool get memuat => _memuat;
  String? get galat => _galat;
  String get kataKunci => _kataKunci;


  List<PelangganSaldo> get items {
    final k = _kataKunci.trim().toLowerCase();
    if (k.isEmpty) return List.unmodifiable(_semua);
    return _semua.where((p) => p.nama.toLowerCase().contains(k)).toList();
  }

  double get totalSaldoKg => _semua.fold(0, (a, p) => a + p.saldoKg);

  void cari(String kata) {
    _kataKunci = kata;
    _beritahu();
  }

  Future<void> muat() async {
    if (_memuat) return;
    _memuat = true;
    _galat = null;
    _beritahu();
    try {
      _semua = await _repo.belumMengambil();
    } on PengambilanGagal catch (e) {
      _galat = e.pesan;
      _cekSesi(e);
    }
    _memuat = false;
    _beritahu();
  }


  Future<HasilPengambilan> catat({
    required int pelangganId,
    required JenisPengambilan jenis,
    required double jumlahKg,
    required DateTime tanggal,
  }) async {
    try {
      final hasil = await _repo.catat(
        pelangganId: pelangganId,
        jenis: jenis,
        jumlahKg: jumlahKg,
        tanggal: tanggal,
      );
      await muat();
      return hasil;
    } on PengambilanGagal catch (e) {
      _cekSesi(e);
      rethrow;
    }
  }


  void _cekSesi(PengambilanGagal e) {
    if (e.status == 401) Sesi.instance.logout();
  }

  void _beritahu() {
    if (_hidup) notifyListeners();
  }

  @override
  void dispose() {
    _hidup = false;
    super.dispose();
  }
}