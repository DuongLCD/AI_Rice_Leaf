import 'dart:convert';
import 'package:http/http.dart' as http;

class OpenMeteoService {
  static const _baseUrl = 'https://api.open-meteo.com/v1/forecast';

  Future<Map<String, dynamic>> fetchWeather(
    double lat,
    double lon, {
    int days = 7,
  }) async {
    final url = Uri.parse(
      '$_baseUrl'
      '?latitude=$lat'
      '&longitude=$lon'
      '&daily='
        'temperature_2m_max,'
        'temperature_2m_min,'
        'temperature_2m_mean,'
        'precipitation_sum,'
        'precipitation_hours,'
        'windspeed_10m_max,'
        'relative_humidity_2m_max,'
        'relative_humidity_2m_min,'
        'cloudcover_mean,'
        'sunshine_duration'
      '&hourly='
        'temperature_2m,'
        'relativehumidity_2m,'
        'precipitation,'
        'cloudcover'
      '&forecast_days=$days'
      '&past_hours=0'
      '&timezone=Asia%2FBangkok',
    );

    final response = await http.get(url);
    if (response.statusCode != 200) {
      throw Exception('Open-Meteo error ${response.statusCode}: ${response.body}');
    }

    final raw = jsonDecode(response.body) as Map<String, dynamic>;

    // ── DEBUG LOG: in raw daily để phát hiện null ──────────────
    final daily = raw['daily'] as Map<String, dynamic>;
    print('[OpenMeteo] daily.time              = ${daily['time']}');
    print('[OpenMeteo] daily.temperature_2m_mean = ${daily['temperature_2m_mean']}');
    print('[OpenMeteo] daily.relative_humidity_2m_max = ${daily['relative_humidity_2m_max']}');
    print('[OpenMeteo] daily.relative_humidity_2m_min = ${daily['relative_humidity_2m_min']}');
    print('[OpenMeteo] daily.precipitation_sum = ${daily['precipitation_sum']}');
    print('[OpenMeteo] daily.cloudcover_mean   = ${daily['cloudcover_mean']}');
    print('[OpenMeteo] daily.sunshine_duration = ${daily['sunshine_duration']}');

    final hourly = raw['hourly'] as Map<String, dynamic>;
    final hTimes = (hourly['time'] as List).cast<String>();
    print('[OpenMeteo] hourly.time[0]  = ${hTimes.isNotEmpty ? hTimes.first : "EMPTY"}');
    print('[OpenMeteo] hourly.time[-1] = ${hTimes.isNotEmpty ? hTimes.last  : "EMPTY"}');
    print('[OpenMeteo] hourly total entries = ${hTimes.length}');
    // In humidity của 48h đầu để kiểm tra giá trị
    final hHum = hourly['relativehumidity_2m'] as List;
    print('[OpenMeteo] hourly.humidity[0..47] = ${hHum.take(48).toList()}');

    return _toInternalFormat(raw, days);
  }

  Map<String, dynamic> _toInternalFormat(
      Map<String, dynamic> raw, int days) {
    final daily  = raw['daily']  as Map<String, dynamic>;
    final hourly = raw['hourly'] as Map<String, dynamic>;

    final dates       = daily['time']                     as List;
    final tMax        = daily['temperature_2m_max']       as List;
    final tMin        = daily['temperature_2m_min']       as List;
    final tMean       = daily['temperature_2m_mean']      as List;
    final precipSum   = daily['precipitation_sum']        as List;
    final windMax     = daily['windspeed_10m_max']        as List;
    final humMax      = daily['relative_humidity_2m_max'] as List;
    final humMin      = daily['relative_humidity_2m_min'] as List;
    final cloudMean   = daily['cloudcover_mean']          as List;
    final sunshineSec = daily['sunshine_duration']        as List;

    final hTimes  = (hourly['time']               as List).cast<String>();
    final hTemp   = hourly['temperature_2m']       as List;
    final hHum    = hourly['relativehumidity_2m']  as List;
    final hPrecip = hourly['precipitation']        as List;
    final hCloud  = hourly['cloudcover']           as List;

    // ── Build dateToIdx map ─────────────────────────────────────
    final Map<String, List<int>> dateToIdx = {};
    for (int i = 0; i < hTimes.length; i++) {
      final dateKey = hTimes[i].substring(0, 10);
      dateToIdx.putIfAbsent(dateKey, () => []).add(i);
    }

    // ── DEBUG: in số giờ tìm được cho từng ngày ─────────────────
    for (int i = 0; i < dates.length && i < days; i++) {
      final ds = dates[i] as String;
      final count = dateToIdx[ds]?.length ?? 0;
      print('[OpenMeteo] dateToIdx[$ds] = $count entries');
    }

    double d(dynamic v) {
      if (v == null) return 0.0;
      if (v is double) return v;
      if (v is int)    return v.toDouble();
      return double.tryParse(v.toString()) ?? 0.0;
    }

    final forecastDays = <Map<String, dynamic>>[];

    for (int i = 0; i < dates.length && i < days; i++) {
      final dateStr  = dates[i] as String;
      final avgHum   = (d(humMax[i]) + d(humMin[i])) / 2.0;
      final sunHours = d(sunshineSec[i]) / 3600.0;

      final idxList = dateToIdx[dateStr] ?? [];
      final hours = <Map<String, dynamic>>[];
      for (final idx in idxList) {
        hours.add({
          'time':      hTimes[idx],
          'temp_c':    d(hTemp[idx]),
          'humidity':  d(hHum[idx]).round(),
          'precip_mm': d(hPrecip[idx]),
          'cloud':     d(hCloud[idx]).round(),
        });
      }

      // ── DEBUG: in daily values cho từng ngày ──────────────────
      print('[OpenMeteo] N${i+1} $dateStr: '
          'tMean=${d(tMean[i]).toStringAsFixed(1)} '
          'avgHum=${avgHum.toStringAsFixed(1)} '
          'precip=${d(precipSum[i]).toStringAsFixed(1)} '
          'hours=${hours.length} '
          'sun=${sunHours.toStringAsFixed(1)}h');

      final month    = int.tryParse(dateStr.substring(5, 7)) ?? 6;
      final isSummer = month >= 4 && month <= 9;

      forecastDays.add({
        'date': dateStr,
        'day': {
          'maxtemp_c':      d(tMax[i]),
          'mintemp_c':      d(tMin[i]),
          'avgtemp_c':      d(tMean[i]),
          'totalprecip_mm': d(precipSum[i]),
          'avghumidity':    avgHum.round(),
          'maxwind_kph':    d(windMax[i]),
          'daily_chance_of_rain': d(precipSum[i]) > 0.1 ? 80 : 10,
          'sunshine_hours': double.parse(sunHours.toStringAsFixed(1)),
        },
        'astro': {
          'sunrise': isSummer ? '05:20 AM' : '06:00 AM',
          'sunset':  isSummer ? '06:20 PM' : '05:30 PM',
        },
        'hour': hours,
      });
    }

    final firstDay = forecastDays.isNotEmpty
        ? forecastDays.first['day'] as Map<String, dynamic>
        : <String, dynamic>{};

    return {
      'current': {
        'temp_c':    (firstDay['avgtemp_c']      as double?) ?? 28.0,
        'humidity':  (firstDay['avghumidity']    as int?)    ?? 75,
        'precip_mm': (firstDay['totalprecip_mm'] as double?) ?? 0.0,
        'cloud':     cloudMean.isNotEmpty ? d(cloudMean[0]).round() : 50,
        'wind_kph':  (firstDay['maxwind_kph']    as double?) ?? 0.0,
      },
      'forecast': {
        'forecastday': forecastDays,
      },
    };
  }
}