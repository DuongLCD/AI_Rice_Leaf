import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class WeatherService {
  Future<Map<String, dynamic>> getWeatherByLocation({
    required double lat,
    required double lon,
  }) async {
    final url = Uri.parse(
      '${ApiConfig.baseUrl}/weather?lat=$lat&lon=$lon',
    );

    final response = await http.get(url);

    if (response.statusCode != 200) {
      throw Exception('Failed to load weather');
    }

    return jsonDecode(response.body);
  }
}
