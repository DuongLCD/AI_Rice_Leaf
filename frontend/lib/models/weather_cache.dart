import 'package:hive/hive.dart';

part 'weather_cache.g.dart';

@HiveType(typeId: 1)
class WeatherCache extends HiveObject {
  @HiveField(0)
  final double lat;

  @HiveField(1)
  final double lon;

  @HiveField(2)
  final Map<String, dynamic> data;

  @HiveField(3)
  final DateTime updatedAt;

  WeatherCache({
    required this.lat,
    required this.lon,
    required this.data,
    required this.updatedAt,
  });
}
