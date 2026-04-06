// ════════════════════════════════════════════════════════════
// BACKEND — lib/services/weather_api_service.dart
// Dùng cho: /weather endpoint → WeatherCard ở home_page
// KHÔNG dùng cho: ScheduleService / risk (đó là OpenMeteoService)
// ════════════════════════════════════════════════════════════
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:dotenv/dotenv.dart';

class WeatherApiService {
  static final _env = DotEnv()..load();

  /// [days] 1–3 (free plan). Mặc định 2.
  Future<Map<String, dynamic>> fetchWeather(
    double lat,
    double lon, {
    int days = 2,
  }) async {
    final apiKey = _env['WEATHER_API_KEY'];
    if (apiKey == null) throw Exception('Missing WEATHER_API_KEY');

    final url = Uri.parse(
      'https://api.weatherapi.com/v1/forecast.json'
      '?key=$apiKey'
      '&q=$lat,$lon'
      '&days=$days'
      '&aqi=yes'
      '&alerts=no'
      '&lang=vi',
    );

    final response = await http.get(url);
    if (response.statusCode != 200) {
      throw Exception('WeatherAPI error: ${response.body}');
    }

    // Trả thẳng raw JSON của WeatherAPI — home_page đọc trực tiếp
    // Format: { location{}, current{temp_c, humidity, cloud, uv,
    //           condition{text,icon}, air_quality{us-epa-index, pm2_5}},
    //           forecast{forecastday[{date, day{}, astro{}, hour[]}]} }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}