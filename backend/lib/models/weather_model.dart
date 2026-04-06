class WeatherSnapshot {
  final double lat;
  final double lon;

  final double temperature;
  final int humidity;
  final int cloud;
  final double uvIndex;

  final bool rain;
  final String summary;
  final DateTime fetchedAt;

  WeatherSnapshot({
    required this.lat,
    required this.lon,
    required this.temperature,
    required this.humidity,
    required this.cloud,
    required this.uvIndex,
    required this.rain,
    required this.summary,
    required this.fetchedAt,
  });
}
