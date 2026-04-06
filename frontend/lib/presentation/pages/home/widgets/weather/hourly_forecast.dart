import 'package:flutter/material.dart';

class HourlyForecast extends StatelessWidget {
  final List<Map<String, dynamic>> hourlyData;

  const HourlyForecast({super.key, required this.hourlyData});

  @override
  Widget build(BuildContext context) {
    if (hourlyData.isEmpty) {
      return const Center(
        child: Text('Không có dữ liệu giờ',
            style: TextStyle(color: Colors.white70)),
      );
    }

    final nowHour    = DateTime.now().hour;
    final screenWidth = MediaQuery.of(context).size.width;
    final itemWidth   = (screenWidth - 64) / 4.2;

    return SizedBox(
      height: 160,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: hourlyData.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final hourData = hourlyData[index];

          // WeatherAPI format: "2025-01-01 14:00"
          // Open-Meteo format: "2025-01-01T14:00"  ← sửa ở đây
          final timeStr = (hourData['time'] ?? '').toString();
          final timePart = timeStr.contains('T')
              ? timeStr.split('T').last          // Open-Meteo
              : timeStr.split(' ').length > 1
                  ? timeStr.split(' ')[1]        // WeatherAPI
                  : timeStr;
          final hour   = int.tryParse(timePart.split(':')[0]) ?? 0;
          final isNow  = hour == nowHour;

          final temp = (hourData['temp_c'] as num?)?.toDouble() ?? 0;
          final icon = hourData['condition']?['icon'] as String? ?? '';

          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: itemWidth,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            decoration: BoxDecoration(
              color: isNow
                  ? Colors.white.withOpacity(0.35)
                  : Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(24),
              border: isNow
                  ? Border.all(color: Colors.white, width: 1.5)
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isNow ? 'Hiện tại' : '${hour}h',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight:
                        isNow ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
                // Nếu có icon URL (WeatherAPI) dùng network image,
                // nếu không (Open-Meteo) dùng icon Material theo mây/mưa
                if (icon.isNotEmpty)
                  Image.network(
                    'https:$icon',
                    width: 50,
                    height: 50,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.cloud, color: Colors.white),
                  )
                else
                  _iconFromData(hourData),
                Text(
                  '${temp.toStringAsFixed(0)}°',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Icon dự phòng khi không có URL (Open-Meteo)
  Widget _iconFromData(Map<String, dynamic> h) {
    final precip = (h['precip_mm'] as num?)?.toDouble() ?? 0;
    final cloud  = (h['cloud']     as num?)?.toDouble() ?? 50;
    IconData icon;
    if (precip > 2)   icon = Icons.grain;
    else if (precip > 0) icon = Icons.water_drop_outlined;
    else if (cloud > 70) icon = Icons.cloud;
    else if (cloud > 30) icon = Icons.wb_cloudy;
    else                 icon = Icons.wb_sunny;
    return Icon(icon, color: Colors.white, size: 30);
  }
}