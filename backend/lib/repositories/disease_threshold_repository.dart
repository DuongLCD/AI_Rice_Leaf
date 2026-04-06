import 'package:postgres/postgres.dart';
import '../models/disease_threshold_model.dart';

class DiseaseThresholdRepository {
  final PostgreSQLConnection _connection;

  // Cache in-memory — tránh query DB mỗi request weather-risk
  List<DiseaseThreshold>? _cache;
  DateTime? _cacheTime;
  static const _cacheDuration = Duration(minutes: 30);

  DiseaseThresholdRepository(this._connection);

  Future<List<DiseaseThreshold>> getAllThresholds({bool forceRefresh = false}) async {
    // Trả cache nếu còn hạn
    if (!forceRefresh &&
        _cache != null &&
        _cacheTime != null &&
        DateTime.now().difference(_cacheTime!) < _cacheDuration) {
      return _cache!;
    }

    try {
      final results = await _connection.query('''
        SELECT
          dataset_name,
          vietnamese_name,
          min_temperature,
          max_temperature,
          opt_temperature,
          min_humidity,
          opt_humidity,
          min_rainfall,
          max_sunlight,
          min_leaf_wetness_hours,
          weight_t,
          weight_h,
          weight_r,
          weight_s,
          weight_lw
        FROM disease_environmental_thresholds
        ORDER BY dataset_name
      ''');

      _cache = results
          .map((row) => DiseaseThreshold.fromMap(row.toColumnMap()))
          .toList();
      _cacheTime = DateTime.now();

      return _cache!;
    } catch (e) {
      print('Lỗi khi lấy ngưỡng bệnh: $e');
      rethrow;
    }
  }

  /// Xoá cache thủ công (dùng khi admin cập nhật threshold)
  void invalidateCache() {
    _cache = null;
    _cacheTime = null;
  }
}