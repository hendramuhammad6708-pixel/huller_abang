
import '../../../core/api_client.dart';
import '../../../core/sesi.dart';

/// Service untuk menghitung pembagian hasil.
class BagiHasilService {
  final ApiClient _api;

  BagiHasilService({ApiClient? api})
      : _api = api ?? Sesi.instance.api;

  Future<ApiJawaban> hitung({
    required double beratBersihKg,
    double? persenUpah,
    double? persenHakOperator,
  }) {
    final body = <String, dynamic>{
  'berat_bersih_kg': beratBersihKg,
  ...?(persenUpah == null
      ? null
      : {'persen_upah': persenUpah}),
  ...?(persenHakOperator == null
      ? null
      : {'persen_hak_operator': persenHakOperator}),
};

    return _api.post('/bagi-hasil', body);
  }
}
