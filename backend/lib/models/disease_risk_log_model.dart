class DiseaseRiskLogModel {
  final int id;
  final int userId;
  final double? latitude;
  final double? longitude;
  final DateTime recordedAt;
  final Map<String, dynamic> riskData;

  DiseaseRiskLogModel.fromMap(Map<String, dynamic> map)
      : id = _safeParseInt(map['id']),
        userId = _safeParseInt(map['user_id']),
        latitude = map['latitude']?.toDouble(),
        longitude = map['longitude']?.toDouble(),
        recordedAt = map['recorded_at'] as DateTime,
        riskData = map['risk_data'] as Map<String, dynamic>;

  static int _safeParseInt(dynamic value) {
    if (value == null) throw Exception('ID không được null');
    if (value is int) return value;
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null) return parsed;
      throw Exception('Không thể parse ID từ String: $value');
    }
    throw Exception('Không thể parse ID: $value (${value.runtimeType})');
  }
}