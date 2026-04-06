import 'package:flutter/material.dart';
import 'hourly_forecast.dart';
import 'weather_info_grid.dart';

class WeatherCard extends StatelessWidget {
  final bool   loading;
  final double? temperature;
  final String  description;
  final String  icon;
  final int?    humidity;
  final int?    clouds;
  final String  uv;
  final int?    aqi;
  final double? pm25;
  final List<Map<String, dynamic>> hourlyData;

  const WeatherCard({
    super.key,
    required this.loading,
    this.temperature,
    required this.description,
    required this.icon,
    this.humidity,
    this.clouds,
    required this.uv,
    this.aqi,
    this.pm25,
    required this.hourlyData,
  });

  @override
  Widget build(BuildContext context) {
    final String bgImagePath =
        _getLocalBackgroundPath(description.toLowerCase());

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // Background image
            Positioned.fill(
              child: loading
                  ? Container(color: Colors.grey[300])
                  : Image.asset(
                      bgImagePath,
                      fit: BoxFit.cover,
                      color: Colors.black.withOpacity(0.15),
                      colorBlendMode: BlendMode.darken,
                      errorBuilder: (_, __, ___) => Image.asset(
                        'assets/weather_card/few_clouds.jpg',
                        fit: BoxFit.cover,
                      ),
                    ),
            ),

            // Gradient overlay
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.25),
                      Colors.black.withOpacity(0.55),
                    ],
                  ),
                ),
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.all(22),
              child: loading
                  ? const SizedBox(
                      height: 220,
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    )
                  : SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Thời tiết',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: Colors.white.withOpacity(0.3)),
                                ),
                                child: const Text(
                                  'Hôm nay',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // Temperature + icon
                          Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (icon.isNotEmpty)
                                  Image.network(
                                    'https:$icon',
                                    width: 80,
                                    height: 80,
                                    errorBuilder: (_, __, ___) => const Icon(
                                        Icons.cloud,
                                        size: 70,
                                        color: Colors.white),
                                  )
                                else
                                  _localWeatherIcon(description),
                                const SizedBox(width: 8),
                                Text(
                                  temperature != null
                                      ? '${temperature!.toStringAsFixed(0)}°'
                                      : '--°',
                                  style: const TextStyle(
                                    fontSize: 72,
                                    fontWeight: FontWeight.w300,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 6),

                          // Description
                          Center(
                            child: Text(
                              description,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),

                          const SizedBox(height: 30),

                          // Hourly forecast
                          HourlyForecast(hourlyData: hourlyData),

                          const SizedBox(height: 24),

                          // Weather info grid — truyền đúng aqi/pm25 từ WeatherAPI
                          WeatherInfoGrid(
                            humidity: humidity,
                            clouds:   clouds,
                            uv:       uv,
                            aqi:      aqi,    // từ WeatherAPI air_quality
                            pm25:     pm25,   // từ WeatherAPI pm2_5
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _localWeatherIcon(String desc) {
    final d = desc.toLowerCase();
    IconData icon;
    if (d.contains('giông') || d.contains('sấm'))       icon = Icons.thunderstorm;
    else if (d.contains('mưa to'))                       icon = Icons.umbrella;
    else if (d.contains('mưa'))                          icon = Icons.grain;
    else if (d.contains('âm u') || d.contains('u ám'))  icon = Icons.cloud;
    else if (d.contains('nhiều mây'))                    icon = Icons.cloud_queue;
    else if (d.contains('ít mây'))                       icon = Icons.wb_cloudy;
    else                                                 icon = Icons.wb_sunny;
    return Icon(icon, size: 70, color: Colors.white);
  }

  String _getLocalBackgroundPath(String desc) {
    if (desc.contains('giông') || desc.contains('sấm') ||
        desc.contains('chớp') || desc.contains('thunder') ||
        desc.contains('storm'))        return 'assets/weather_card/thunderstorm.jpg';
    if (desc.contains('mưa phùn') || desc.contains('drizzle') ||
        desc.contains('phun sương'))   return 'assets/weather_card/drizzle.jpg';
    if (desc.contains('mây rải rác') || desc.contains('ít mây') ||
        desc.contains('few clouds') ||
        desc.contains('scattered clouds')) return 'assets/weather_card/few_clouds.jpg';
    if (desc.contains('mây đen') || desc.contains('u ám') ||
        desc.contains('overcast') || desc.contains('trời âm u') ||
        desc.contains('âm u'))         return 'assets/weather_card/overcast.jpg';
    if (desc.contains('mưa') || desc.contains('rain') ||
        desc.contains('shower'))        return 'assets/weather_card/rain.jpg';
    if (desc.contains('nắng') || desc.contains('clear') ||
        desc.contains('sunny') || desc.contains('trời quang') ||
        desc.contains('quang'))         return 'assets/weather_card/sunny.jpg';
    if (desc.contains('nhiều mây') || desc.contains('cloud') ||
        desc.contains('mây'))           return 'assets/weather_card/cloudy.jpg';
    return 'assets/weather_card/few_clouds.jpg';
  }
}