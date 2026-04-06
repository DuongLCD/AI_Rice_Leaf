import 'dart:convert';
import 'package:shelf/shelf.dart';
import '../services/weather_api_service.dart';

class WeatherController {
  final WeatherApiService weatherService;

  WeatherController(this.weatherService);

  Future<Response> getWeather(Request request) async {
    final lat = double.tryParse(request.url.queryParameters['lat'] ?? '');
    final lon = double.tryParse(request.url.queryParameters['lon'] ?? '');

    if (lat == null || lon == null) {
      return Response.badRequest(
        body: jsonEncode({'error': 'Missing lat or lon'}),
        headers: {'Content-Type': 'application/json'},
      );
    }

    try {
      final weather = await weatherService.fetchWeather(lat, lon);

      return Response.ok(
        jsonEncode(weather),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e, stack) {
      print('WeatherController error: $e');
      print(stack);

      return Response.internalServerError(
        body: jsonEncode({'error': e.toString()}),
        headers: {'Content-Type': 'application/json'},
      );
    }
  }
}
