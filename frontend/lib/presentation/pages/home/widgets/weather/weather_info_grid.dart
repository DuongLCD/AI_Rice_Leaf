import 'package:flutter/material.dart';

class WeatherInfoGrid extends StatelessWidget {
  final int?    humidity;
  final int?    clouds;
  final String  uv;
  final int?    aqi;
  final double? pm25;

  const WeatherInfoGrid({
    super.key,
    this.humidity,
    this.clouds,
    required this.uv,
    this.aqi,
    this.pm25,
  });

  @override
  Widget build(BuildContext context) {
    // Items động: AQI và PM2.5 chỉ hiện khi có data (WeatherAPI)
    // Khi dùng Open-Meteo → 3 items, WeatherAPI → 5 items
    final items = <_GridItem>[
      _GridItem(Icons.water_drop_outlined, 'Độ ẩm',
          humidity != null ? '$humidity%' : '--'),
      _GridItem(Icons.cloud_outlined, 'Mây',
          clouds != null ? '$clouds%' : '--'),
      _GridItem(Icons.wb_sunny_outlined, 'UV',
          uv.isNotEmpty ? uv : '--'),
      if (aqi  != null) _GridItem(Icons.air,    _aqiLabel(aqi),  aqi.toString(),  _aqiColor(aqi)),
      if (pm25 != null) _GridItem(Icons.blur_on, 'PM2.5',         '${pm25!.toStringAsFixed(1)} µg/m³'),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing   = 10.0;
        const cols      = 2;
        final itemWidth = (constraints.maxWidth - spacing * (cols - 1)) / cols;

        // Dùng Wrap để không bao giờ bị ô lẻ trôi ra
        return Wrap(
          spacing:    spacing,
          runSpacing: spacing,
          children: items
              .map((item) => SizedBox(
                    width: itemWidth,
                    child: _buildCell(item),
                  ))
              .toList(),
        );
      },
    );
  }

  Widget _buildCell(_GridItem item) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: item.iconBg.withOpacity(0.28),
              shape: BoxShape.circle,
            ),
            child: Icon(item.icon, color: item.valueColor, size: 15),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.value,
                  style: TextStyle(
                    color: item.valueColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  item.label,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── AQI helpers ──────────────────────────────────────────────
  Color _aqiColor(int? v) {
    switch (v) {
      case 1:  return Colors.greenAccent;
      case 2:  return Colors.yellowAccent;
      case 3:  return Colors.orange;
      case 4:  return Colors.redAccent;
      case 5:  return Colors.purple;
      case 6:  return const Color(0xFFD50000);
      default: return Colors.grey;
    }
  }

  String _aqiLabel(int? v) {
    switch (v) {
      case 1:  return 'Tốt';
      case 2:  return 'Trung bình';
      case 3:  return 'Nhạy cảm';
      case 4:  return 'Có hại';
      case 5:  return 'Nguy hiểm';
      case 6:  return 'Rất nguy hiểm';
      default: return 'AQI';
    }
  }
}

// Data class nội bộ
class _GridItem {
  final IconData icon;
  final String   label;
  final String   value;
  final Color    valueColor;
  final Color    iconBg;

  _GridItem(
    this.icon,
    this.label,
    this.value, [
    Color? color,
  ])  : valueColor = color ?? Colors.white,
        iconBg     = color ?? Colors.white;
}