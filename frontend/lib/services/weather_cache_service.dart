import 'package:hive/hive.dart';

class WeatherCacheService {
  static const String _boxName = 'weather_cache';

  /// init hive (gọi ở main)
  static Future<void> init() async {
    await Hive.openBox<Map>(_boxName);
  }

  /// key theo vị trí
  String _key(double lat, double lon) => '${lat}_$lon';

  /// Lưu cache
  Future<void> saveWeather({
    required double lat,
    required double lon,
    required Map<String, dynamic> data,
  }) async {
    final box = Hive.box<Map>(_boxName);

    await box.put(
      _key(lat, lon),
      {
        'data': data,
        'cachedAt': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Lấy cache
  Map<String, dynamic>? getWeather(double lat, double lon) {
    final box = Hive.box<Map>(_boxName);
    final raw = box.get(_key(lat, lon));

    if (raw == null) return null;

    return {
      'data': Map<String, dynamic>.from(raw['data']),
      'cachedAt': DateTime.parse(raw['cachedAt']),
    };
  }

  /// Cache còn hợp lệ không
  bool isCacheValid(
    double lat,
    double lon, {
    Duration maxAge = const Duration(hours: 3),
  }) {
    final cached = getWeather(lat, lon);
    if (cached == null) return false;

    final cachedAt = cached['cachedAt'] as DateTime;
    return DateTime.now().difference(cachedAt) <= maxAge;
  }

  /// Xoá cache
  Future<void> clear(double lat, double lon) async {
    final box = Hive.box<Map>(_boxName);
    await box.delete(_key(lat, lon));
  }

  /// Clear all
  Future<void> clearAll() async {
    final box = Hive.box<Map>(_boxName);
    await box.clear();
  }
}
