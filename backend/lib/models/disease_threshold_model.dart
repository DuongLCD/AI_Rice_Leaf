class DiseaseThreshold {
  final String datasetName;
  final String vietnameseName;

  // Ngưỡng môi trường
  final double? minTemperature;
  final double? maxTemperature;
  final double? optTemperature;
  final double? minHumidity;
  final double? optHumidity;
  final double? minRainfall;
  final double? maxSunlight;
  final double? minLeafWetnessHours;

  // Trọng số fuzzy (đọc từ DB — tổng = 1.0)
  final double weightT;
  final double weightH;
  final double weightR;
  final double weightS;
  final double weightLW;

  DiseaseThreshold({
    required this.datasetName,
    required this.vietnameseName,
    this.minTemperature,
    this.maxTemperature,
    this.optTemperature,
    this.minHumidity,
    this.optHumidity,
    this.minRainfall,
    this.maxSunlight,
    this.minLeafWetnessHours,
    this.weightT  = 0.25,
    this.weightH  = 0.35,
    this.weightR  = 0.20,
    this.weightS  = 0.10,
    this.weightLW = 0.10,
  });

  factory DiseaseThreshold.fromMap(Map<String, dynamic> map) {
    double? safeParse(dynamic value) {
      if (value == null) return null;
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is String) return double.tryParse(value.trim());
      return double.tryParse(value.toString());
    }

    double safeWeight(dynamic value, double fallback) =>
        safeParse(value) ?? fallback;

    return DiseaseThreshold(
      datasetName:           map['dataset_name']   as String,
      vietnameseName:        map['vietnamese_name'] as String,
      minTemperature:        safeParse(map['min_temperature']),
      maxTemperature:        safeParse(map['max_temperature']),
      optTemperature:        safeParse(map['opt_temperature']),
      minHumidity:           safeParse(map['min_humidity']),
      optHumidity:           safeParse(map['opt_humidity']),
      minRainfall:           safeParse(map['min_rainfall']),
      maxSunlight:           safeParse(map['max_sunlight']),
      minLeafWetnessHours:   safeParse(map['min_leaf_wetness_hours']),
      weightT:               safeWeight(map['weight_t'],  0.25),
      weightH:               safeWeight(map['weight_h'],  0.35),
      weightR:               safeWeight(map['weight_r'],  0.20),
      weightS:               safeWeight(map['weight_s'],  0.10),
      weightLW:              safeWeight(map['weight_lw'], 0.10),
    );
  }
}