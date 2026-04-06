import 'dart:convert';
import 'package:postgres/postgres.dart';
import '../models/disease_risk_log_model.dart';

class DiseaseRiskLogRepository {
  final PostgreSQLConnection db;

  DiseaseRiskLogRepository(this.db);

  // ================= CREATE RISK LOG =================
  Future<void> createRiskLog({
    required int? userId,
    required double lat,
    required double lon,
    required Map<String, dynamic> riskData,
  }) async {
    await db.execute(
      '''
      INSERT INTO disease_risk_logs (user_id, latitude, longitude, risk_data)
      VALUES (@userId, @lat, @lon, @riskData::jsonb)
      ''',
      substitutionValues: {
        'userId': userId,
        'lat': lat,
        'lon': lon,
        'riskData': jsonEncode(riskData),
      },
    );
  }

  // ================= GET HISTORY (hỗ trợ filter nâng cao mức 2) =================
  Future<List<DiseaseRiskLogModel>> getHistory({
    required int userId,
    String? fromDate,
    String? toDate,
    int limit = 50,
    List<String>? riskLevels,  // filter theo highest_risk (Cao, Trung bình, Thấp)
  }) async {
    var query = '''
      SELECT id, user_id, latitude, longitude, recorded_at, risk_data
      FROM disease_risk_logs
      WHERE user_id = @userId
    ''';
    final values = <String, dynamic>{'userId': userId};

    if (fromDate != null) {
      query += ' AND recorded_at >= @fromDate';
      values['fromDate'] = fromDate;
    }
    if (toDate != null) {
      query += ' AND recorded_at <= @toDate';
      values['toDate'] = toDate;
    }

    // Filter theo highest_risk trong jsonb
    if (riskLevels != null && riskLevels.isNotEmpty) {
      final placeholders = List.generate(riskLevels.length, (i) => '@rl$i').join(', ');
      query += ' AND (risk_data->>\'highest_risk\') IN ($placeholders)';
      for (var i = 0; i < riskLevels.length; i++) {
        values['rl$i'] = riskLevels[i];
      }
    }

    query += ' ORDER BY recorded_at DESC LIMIT @limit';
    values['limit'] = limit;

    try {
      final results = await db.query(query, substitutionValues: values);

      return results.map((row) {
        final map = row.toColumnMap();
        return DiseaseRiskLogModel.fromMap(map);
      }).toList();
    } catch (e) {
      print('Error getHistory risk logs: $e');
      rethrow;
    }
  }
}