import 'package:postgres/postgres.dart';
import '../models/weather_model.dart';

class WeatherRepository {
  final PostgreSQLConnection db;

  WeatherRepository(this.db);

  Future<void> insert(WeatherSnapshot w) async {
    await db.execute(
      '''
      INSERT INTO weather_snapshots (
        lat,
        lon,
        temperature,
        humidity,
        cloud,
        uv_index,
        rain,
        summary,
        fetched_at
      ) VALUES (
        @lat,
        @lon,
        @temperature,
        @humidity,
        @cloud,
        @uvIndex,
        @rain,
        @summary,
        @fetchedAt
      )
      ''',
      substitutionValues: {
        'lat': w.lat,
        'lon': w.lon,
        'temperature': w.temperature,
        'humidity': w.humidity,
        'cloud': w.cloud,
        'uvIndex': w.uvIndex,
        'rain': w.rain,
        'summary': w.summary,
        'fetchedAt': w.fetchedAt,
      },
    );
  }

  Future<Map<String, dynamic>?> getLatest(
    double lat,
    double lon,
  ) async {
    final result = await db.query(
      '''
      SELECT
        temperature,
        humidity,
        cloud,
        uv_index,
        rain,
        summary,
        fetched_at
      FROM weather_snapshots
      WHERE lat = @lat AND lon = @lon
      ORDER BY fetched_at DESC
      LIMIT 1
      ''',
      substitutionValues: {
        'lat': lat,
        'lon': lon,
      },
    );

    if (result.isEmpty) {
      return null;
    }

    final row = result.first;

    return {
      'temperature': row[0],
      'humidity': row[1],
      'cloud': row[2],
      'uv_index': row[3],
      'rain': row[4],
      'summary': row[5],
      'fetched_at': (row[6] as DateTime).toIso8601String(),
    };
  }

  Future<DateTime?> getLastFetchedTime(
    double lat,
    double lon,
  ) async {
    final result = await db.query(
      '''
      SELECT fetched_at
      FROM weather_snapshots
      WHERE lat = @lat AND lon = @lon
      ORDER BY fetched_at DESC
      LIMIT 1
      ''',
      substitutionValues: {
        'lat': lat,
        'lon': lon,
      },
    );

    if (result.isEmpty) {
      return null;
    }

    return result.first[0] as DateTime;
  }

  Future<List<Map<String, dynamic>>> getHistory(
    double lat,
    double lon, {
    int limit = 10,
  }) async {
    final result = await db.query(
      '''
      SELECT
        temperature,
        humidity,
        cloud,
        uv_index,
        rain,
        summary,
        fetched_at
      FROM weather_snapshots
      WHERE lat = @lat AND lon = @lon
      ORDER BY fetched_at DESC
      LIMIT @limit
      ''',
      substitutionValues: {
        'lat': lat,
        'lon': lon,
        'limit': limit,
      },
    );

    return result.map((row) {
      return {
        'temperature': row[0],
        'humidity': row[1],
        'cloud': row[2],
        'uv_index': row[3],
        'rain': row[4],
        'summary': row[5],
        'fetched_at': (row[6] as DateTime).toIso8601String(),
      };
    }).toList();
  }
}
