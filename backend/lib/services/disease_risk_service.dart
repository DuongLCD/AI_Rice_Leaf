import 'dart:math';
import 'package:intl/intl.dart';
import '../models/disease_threshold_model.dart';

class DiseaseRiskService {
  Map<String, dynamic> computeRisk(
    Map<String, dynamic> weatherJson,
    List<DiseaseThreshold> thresholds,
  ) {
    final w = _extractWeather(weatherJson);
    final List<Map<String, dynamic>> risks = [];

    for (final t in thresholds) {
      final fT  = _fuzzyTemperature(w.temp, t);
      final fH  = _fuzzyHumidity(w.humidity, t);
      final fR  = _fuzzyRainfall(w.rainfall, t);
      final fS  = _fuzzySunlight(w.sunlightHours, t);
      final fLW = (w.leafWetnessHours / 12.0).clamp(0.0, 1.0);

      final score = (t.weightT  * fT)
                  + (t.weightH  * fH)
                  + (t.weightR  * fR)
                  + (t.weightS  * fS)
                  + (t.weightLW * fLW);

      final rounded = double.parse(score.toStringAsFixed(3));

      risks.add({
        'dataset_name':    t.datasetName,
        'vietnamese_name': t.vietnameseName,
        'risk_level':      _toRiskLevel(rounded),
        'score':           rounded,
        'details': {
          'fT':  _r2(fT),
          'fH':  _r2(fH),
          'fR':  _r2(fR),
          'fS':  _r2(fS),
          'fLW': _r2(fLW),
          'temp_c':             w.temp,
          'humidity_pct':       w.humidity,
          'rainfall_mm':        w.rainfall,
          'sunlight_h':         w.sunlightHours,
          'leaf_wetness_hours': w.leafWetnessHours,
        },
      });
    }

    final healthyList  = risks.where(_isHealthy).toList();
    final healthyEntry = healthyList.isNotEmpty
        ? healthyList.reduce((a, b) =>
            (a['score'] as double) > (b['score'] as double) ? a : b)
        : null;

    // top_diseases: chỉ bệnh có level Cao/Trung bình (dùng cho /weather-risk UI)
    final highRisks = risks
        .where((r) => !_isHealthy(r) && r['risk_level'] != 'Thấp')
        .toList()
      ..sort((a, b) =>
          (b['score'] as double).compareTo(a['score'] as double));

    return {
      'top_diseases': highRisks.take(5).toList(),
      // FIX: thêm 'all_risks' — TẤT CẢ bệnh kể cả level=Thấp
      // schedule_service dùng field này để lấy score chính xác
      // kể cả khi score < 0.35
      'all_risks':    risks.where((r) => !_isHealthy(r)).toList(),
      'healthy':      healthyEntry,
      'sunlight_hours_estimated': w.sunlightHours,
      'leaf_wetness_hours':       w.leafWetnessHours,
      'weather_summary': {
        'temp_c':       w.temp,
        'humidity_pct': w.humidity,
        'rainfall_mm':  w.rainfall,
        'sunlight_h':   w.sunlightHours,
        'lwh':          w.leafWetnessHours,
      },
      'message': _buildMessage(healthyEntry, highRisks.length),
    };
  }

  // ── Fuzzy functions ───────────────────────────────────────────────────

  double _fuzzyTemperature(double T, DiseaseThreshold t) {
    final tMin = t.minTemperature;
    final tMax = t.maxTemperature;
    final tOpt = t.optTemperature;
    if (tMin == null || tMax == null) return 0.0;
    if (T <= tMin || T >= tMax) return 0.0;
    if (tOpt == null) return ((T - tMin) / (tMax - tMin)).clamp(0.0, 1.0);
    if (T <= tOpt) return (T - tMin) / (tOpt - tMin);
    return (tMax - T) / (tMax - tOpt);
  }

  double _fuzzyHumidity(double H, DiseaseThreshold t) {
    final hMin = t.minHumidity;
    final hOpt = t.optHumidity;
    if (hMin == null) return 0.0;
    if (H < hMin) return 0.0;
    if (hOpt == null || H >= hOpt) return 1.0;
    return (H - hMin) / (hOpt - hMin);
  }

  double _fuzzyRainfall(double R, DiseaseThreshold t) {
    final rMin = t.minRainfall;
    if (rMin == null || rMin == 0) return rMin == 0 ? 0.5 : 0.0;
    if (R < rMin) return 0.0;
    return ((R - rMin) / (50.0 - rMin)).clamp(0.0, 1.0);
  }

  double _fuzzySunlight(double S, DiseaseThreshold t) {
    final sMax = t.maxSunlight;
    if (sMax == null || sMax == 0) return 0.5;
    if (S >= sMax) return 0.0;
    return ((sMax - S) / sMax).clamp(0.0, 1.0);
  }

  // ── Weather extraction ────────────────────────────────────────────────

  _WeatherData _extractWeather(Map<String, dynamic> json) {
    final current    = json['current']  as Map<String, dynamic>;
    final forecastDay =
        (json['forecast']['forecastday'] as List).first as Map<String, dynamic>;
    final day   = forecastDay['day']  as Map<String, dynamic>;
    final hours = forecastDay['hour'] as List;

    double s(dynamic v) {
      if (v == null) return 0.0;
      if (v is double) return v;
      if (v is int)    return v.toDouble();
      return double.tryParse(v.toString()) ?? 0.0;
    }

    final lwh = hours
        .where((h) => s(h['humidity']) >= 90.0 || s(h['precip_mm']) > 0.1)
        .length
        .toDouble();

    // Ưu tiên sunshine_hours thực tế từ Open-Meteo
    final sunshineHours = day['sunshine_hours'] != null
        ? s(day['sunshine_hours'])
        : _estimateSunlight(json, current);

    return _WeatherData(
      temp:             s(day['avgtemp_c']      ?? current['temp_c']),
      humidity:         s(day['avghumidity']    ?? current['humidity']),
      rainfall:         s(day['totalprecip_mm'] ?? current['precip_mm']),
      sunlightHours:    sunshineHours,
      leafWetnessHours: lwh,
    );
  }

  double _estimateSunlight(
      Map<String, dynamic> json, Map<String, dynamic> current) {
    try {
      final astro = (json['forecast']['forecastday'] as List)
          .first['astro'] as Map<String, dynamic>;
      final sunrise  = _parseTimeToHours(astro['sunrise'] as String);
      final sunset   = _parseTimeToHours(astro['sunset']  as String);
      final daylight = (sunset - sunrise).abs();
      final cloud    = (current['cloud'] as num) / 100.0;
      return max(0.0, double.parse(
          (daylight * (1 - cloud) * 0.9).toStringAsFixed(1)));
    } catch (_) {
      return 6.0;
    }
  }

  double _parseTimeToHours(String t) {
    final dt = DateFormat('h:mm a').parse(t);
    return dt.hour + dt.minute / 60.0;
  }

  // ── Helpers ───────────────────────────────────────────────────────────

  String _toRiskLevel(double score) {
    if (score >= 0.65) return 'Cao';
    if (score >= 0.35) return 'Trung bình';
    return 'Thấp';
  }

  bool _isHealthy(Map<String, dynamic> r) {
    final name = (r['vietnamese_name'] ?? r['dataset_name'] ?? '')
        .toString().toLowerCase();
    return name.contains('khỏe') || name.contains('healthy');
  }

  String _buildMessage(Map<String, dynamic>? healthyEntry, int riskCount) {
    if (healthyEntry != null && riskCount == 0)
      return 'Thời tiết thuận lợi, lúa phát triển khỏe mạnh.';
    if (healthyEntry != null && riskCount > 0)
      return 'Lúa đang khỏe nhưng có $riskCount bệnh cần theo dõi.';
    if (riskCount == 0)
      return 'Thời tiết hiện tại ít nguy cơ bệnh phát triển mạnh.';
    return 'Có $riskCount bệnh có nguy cơ trong điều kiện thời tiết này.';
  }

  double _r2(double v) => double.parse(v.toStringAsFixed(2));
}

class _WeatherData {
  final double temp;
  final double humidity;
  final double rainfall;
  final double sunlightHours;
  final double leafWetnessHours;

  const _WeatherData({
    required this.temp,
    required this.humidity,
    required this.rainfall,
    required this.sunlightHours,
    required this.leafWetnessHours,
  });
}