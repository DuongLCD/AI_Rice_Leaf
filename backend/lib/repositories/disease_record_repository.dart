import 'package:postgres/postgres.dart';
import '../models/disease_record_model.dart';

class DiseaseRecordRepository {
  final PostgreSQLConnection db;

  DiseaseRecordRepository(this.db);

  // ================= GET BY FIELD =================
  Future<List<DiseaseRecord>> getByField(int fieldId) async {
    final results = await db.query(
      '''
      SELECT id, field_id, image_url, disease_name, confidence,
             advice, status, created_at, updated_at
      FROM disease_records
      WHERE field_id = @fieldId
      ORDER BY created_at DESC
      ''',
      substitutionValues: {'fieldId': fieldId},
    );
    return results.map((row) => DiseaseRecord.fromDb(row)).toList();
  }

  // ================= CREATE =================
  Future<DiseaseRecord> create(DiseaseRecord record) async {
    final result = await db.query(
      '''
      INSERT INTO disease_records
      (field_id, image_url, disease_name, confidence, advice, status)
      VALUES (@fieldId, @imageUrl, @diseaseName, @confidence, @advice, @status)
      RETURNING id, field_id, image_url, disease_name, confidence,
                advice, status, created_at, updated_at
      ''',
      substitutionValues: {
        'fieldId':     record.fieldId,
        'imageUrl':    record.imageUrl,
        'diseaseName': record.diseaseName,
        'confidence':  record.confidence,
        'advice':      record.advice,
        'status':      record.status,
      },
    );
    return DiseaseRecord.fromDb(result.first);
  }

  // ================= UPDATE STATUS =================
  Future<void> updateStatus(int id, String status) async {
    await db.query(
      '''
      UPDATE disease_records
      SET status = @status, updated_at = NOW()
      WHERE id = @id
      ''',
      substitutionValues: {'status': status, 'id': id},
    );
  }

  // ================= GET HISTORY =================
  Future<List<DiseaseRecord>> getHistory({
    int? userId,
    int? fieldId,
    String? fromDate,
    String? toDate,
    int limit = 50,
    List<String>? diseaseNames,
  }) async {
  var query = '''
    SELECT dr.id, dr.field_id, dr.image_url, dr.disease_name,
           dr.confidence, dr.advice, dr.status, dr.created_at, dr.updated_at
    FROM disease_records dr
    JOIN fields f ON f.id = dr.field_id
    WHERE 1=1
  ''';

    final values = <String, dynamic>{};
    if (userId != null) {
    query += ' AND f.user_id = @userId'; 
    values['userId'] = userId;
    }
    if (fieldId != null) {
      query += ' AND dr.field_id = @fieldId';
      values['fieldId'] = fieldId;
    }
    if (fromDate != null) {
      query += ' AND created_at >= @fromDate';
      values['fromDate'] = fromDate;
    }
    if (toDate != null) {
      query += ' AND created_at <= @toDate';
      values['toDate'] = toDate;
    }
    if (diseaseNames != null && diseaseNames.isNotEmpty) {
      final placeholders =
          List.generate(diseaseNames.length, (i) => '@dn$i').join(', ');
      query += ' AND disease_name IN ($placeholders)';
      for (var i = 0; i < diseaseNames.length; i++) {
        values['dn$i'] = diseaseNames[i];
      }
    }

    query += ' ORDER BY created_at DESC LIMIT @limit';
    values['limit'] = limit;

    final results = await db.query(query, substitutionValues: values);
    return results.map((row) => DiseaseRecord.fromDb(row)).toList();
  }

  // ================= CẢNH BÁO TÁI PHÁT =================
  // FIX: COALESCE(updated_at, created_at) để tránh NULL sort sai
  Future<DiseaseRecord?> getLastRecovered({
    required int fieldId,
    required String diseaseName,
  }) async {
    final results = await db.query(
      '''
      SELECT id, field_id, image_url, disease_name, confidence,
             advice, status, created_at, updated_at
      FROM disease_records
      WHERE field_id = @fieldId
        AND disease_name = @diseaseName
        AND status = 'recovered'
      ORDER BY COALESCE(updated_at, created_at) DESC
      LIMIT 1
      ''',
      substitutionValues: {'fieldId': fieldId, 'diseaseName': diseaseName},
    );
    if (results.isEmpty) return null;
    return DiseaseRecord.fromDb(results.first);
  }

  // ================= THEO DÕI TIẾN ĐỘ PHỤC HỒI =================
  Future<DiseaseRecord?> getLatestActive({
    required int fieldId,
    required String diseaseName,
  }) async {
    final results = await db.query(
      '''
      SELECT id, field_id, image_url, disease_name, confidence,
             advice, status, created_at, updated_at
      FROM disease_records
      WHERE field_id = @fieldId
        AND disease_name = @diseaseName
        AND status = 'active'
      ORDER BY created_at DESC
      LIMIT 1
      ''',
      substitutionValues: {'fieldId': fieldId, 'diseaseName': diseaseName},
    );
    if (results.isEmpty) return null;
    return DiseaseRecord.fromDb(results.first);
  }

  // ================= RECORD GẦN NHẤT BẤT KỲ STATUS =================
  // Dùng cho checkTrend khi bệnh đang tái phát (không còn 'active')
  // → lấy record cũ nhất (active hoặc recovered) để so sánh confidence
  Future<DiseaseRecord?> getLatestAny({
    required int fieldId,
    required String diseaseName,
  }) async {
    final results = await db.query(
      '''
      SELECT id, field_id, image_url, disease_name, confidence,
             advice, status, created_at, updated_at
      FROM disease_records
      WHERE field_id = @fieldId
        AND disease_name = @diseaseName
        AND status IN ('active', 'recovered')
      ORDER BY COALESCE(updated_at, created_at) DESC
      LIMIT 1
      ''',
      substitutionValues: {'fieldId': fieldId, 'diseaseName': diseaseName},
    );
    if (results.isEmpty) return null;
    return DiseaseRecord.fromDb(results.first);
  }

  // ================= SO SÁNH GIỮA CÁC RUỘNG =================
  Future<List<Map<String, dynamic>>> getSummaryByFields(
    List<int> fieldIds,
  ) async {
    if (fieldIds.isEmpty) return [];

    final placeholders =
        List.generate(fieldIds.length, (i) => '@fid$i').join(', ');
    final values = <String, dynamic>{};
    for (var i = 0; i < fieldIds.length; i++) {
      values['fid$i'] = fieldIds[i];
    }

    final countResults = await db.query(
      '''
      SELECT
        field_id,
        COUNT(*)                                           AS total,
        COUNT(*) FILTER (WHERE status = 'active')         AS active,
        COUNT(*) FILTER (WHERE status = 'recovered')      AS recovered,
        COUNT(*) FILTER (WHERE status = 'incorrect')      AS incorrect,
        ROUND(AVG(confidence)::numeric, 4)                AS avg_confidence
      FROM disease_records
      WHERE field_id IN ($placeholders)
      GROUP BY field_id
      ''',
      substitutionValues: values,
    );

    final topDiseaseResults = await db.query(
      '''
      SELECT DISTINCT ON (field_id)
        field_id,
        disease_name,
        COUNT(*) AS cnt
      FROM disease_records
      WHERE field_id IN ($placeholders)
      GROUP BY field_id, disease_name
      ORDER BY field_id, cnt DESC
      ''',
      substitutionValues: values,
    );

    final topDiseaseMap = <int, String>{};
    for (final row in topDiseaseResults) {
      topDiseaseMap[row[0] as int] = row[1] as String;
    }

    return countResults.map((row) {
      final fieldId   = row[0] as int;
      final total     = (row[1] as int?) ?? 0;
      final active    = (row[2] as int?) ?? 0;
      final recovered = (row[3] as int?) ?? 0;
      final incorrect = (row[4] as int?) ?? 0;
      final avgConf   = double.tryParse(row[5]?.toString() ?? '0') ?? 0.0;
      final accuracy  = total > 0 ? ((total - incorrect) / total * 100) : 0.0;

      return {
        'fieldId':       fieldId,
        'total':         total,
        'active':        active,
        'recovered':     recovered,
        'incorrect':     incorrect,
        'avgConfidence': double.parse(avgConf.toStringAsFixed(4)),
        'aiAccuracy':    double.parse(accuracy.toStringAsFixed(1)),
        'topDisease':    topDiseaseMap[fieldId] ?? '-',
      };
    }).toList();
  }
}