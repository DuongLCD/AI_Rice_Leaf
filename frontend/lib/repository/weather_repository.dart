import '../services/weather_cache_service.dart';
import '../services/weather_service.dart';

class WeatherRepository {
  final WeatherService api;
  final WeatherCacheService cache;

  WeatherRepository({
    required this.api,
    required this.cache,
  });

  Future<Map<String, dynamic>> loadWeather(
    double lat,
    double lon,
  ) async {
    // Cache còn mới → dùng ngay
    if (cache.isCacheValid(lat, lon)) {
      return cache.getWeather(lat, lon)!['data'];
    }

    try {
      // Gọi backend
      final data = await api.getWeatherByLocation(lat: lat, lon: lon);

      // Save cache
      await cache.saveWeather(
        lat: lat,
        lon: lon,
        data: data,
      );

      return data;
    } catch (e) {
      //Offline → fallback cache
      final cached = cache.getWeather(lat, lon);
      if (cached != null) {
        return cached['data'];
      }
      rethrow;
    }
  }
}
