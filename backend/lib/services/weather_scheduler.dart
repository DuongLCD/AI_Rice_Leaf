import 'dart:async';
import '../repositories/weather_repository.dart';
import '../services/weather_api_service.dart';
import '../models/weather_model.dart';

class WeatherScheduler {
  final WeatherApiService api;
  final WeatherRepository repo;

  // Vị trí cố định (có thể mở rộng sau)
  final double lat;
  final double lon;

  WeatherScheduler({
    required this.api,
    required this.repo,
    required this.lat,
    required this.lon,
  });

  /// Bắt đầu scheduler
  void start() {
    // chạy mỗi 1 phút để kiểm tra
    Timer.periodic(const Duration(minutes: 1), (_) async {
      if (await _shouldRun()) {
        await _run();
      }
    });
  }

  /// ⏰ Kiểm tra có đúng khung giờ & đủ 3h chưa
  Future<bool> _shouldRun() async {
    final now = DateTime.now();

    if (!_isInAllowedTime(now)) {
      return false;
    }

    final lastFetched = await repo.getLastFetchedTime(lat, lon);
    if (lastFetched == null) {
      return true;
    }

    final diff = now.difference(lastFetched);
    return diff.inHours >= 3;
  }

  bool _isInAllowedTime(DateTime now) {
    final minutesNow = now.hour * 60 + now.minute;
    final start = 5 * 60 + 30;   // 05:30
    final end = 23 * 60 + 30;    // 23:30

    return minutesNow >= start && minutesNow <= end;
  }

  Future<void> _run() async {
  final raw = await api.fetchWeather(lat, lon);
  final current = raw['current'];

  final snapshot = WeatherSnapshot(
    lat: lat,
    lon: lon,
    temperature: current['temp_c'].toDouble(),
    humidity: current['humidity'],
    cloud: current['cloud'],
    uvIndex: current['uv'].toDouble(),
    rain: current['precip_mm'] > 0,
    summary: current['condition']['text'],
    fetchedAt: DateTime.now(),
  );

  await repo.insert(snapshot);
  }
}
