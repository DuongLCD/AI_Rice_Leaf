import 'dart:convert';
import 'package:postgres/postgres.dart';
import '../models/schedule_model.dart';

class ScheduleRepository {
  final PostgreSQLConnection db;
  ScheduleRepository(this.db);

  static const _cols = '''
    id, disease_record_id, field_id, disease_name,
    growth_stage, month, previous_treatment, extra_notes,
    risk_timeline, schedule_data, status, created_at, updated_at
  ''';

  // ── CREATE ───────────────────────────────────────────────────
  Future<TreatmentSchedule> create({
    required int diseaseRecordId,
    required int fieldId,
    required String diseaseName,
    String? growthStage,
    int? month,
    String? previousTreatment,
    String? extraNotes,
    required List<Map<String, dynamic>> riskTimeline,
    required List<Map<String, dynamic>> scheduleData,
  }) async {
    final result = await db.query(
      '''
      INSERT INTO treatment_schedules
        (disease_record_id, field_id, disease_name,
         growth_stage, month, previous_treatment, extra_notes,
         risk_timeline, schedule_data)
      VALUES
        (@drId, @fId, @dName,
         @gStage, @month, @prev, @notes,
         @rt::jsonb, @sd::jsonb)
      RETURNING $_cols
      ''',
      substitutionValues: {
        'drId':   diseaseRecordId,
        'fId':    fieldId,
        'dName':  diseaseName,
        'gStage': growthStage,
        'month':  month,
        'prev':   previousTreatment,
        'notes':  extraNotes,
        'rt':     jsonEncode(riskTimeline),
        'sd':     jsonEncode(scheduleData),
      },
    );
    return TreatmentSchedule.fromDb(result.first);
  }

  // ── GET BY DISEASE RECORD ────────────────────────────────────
  Future<TreatmentSchedule?> getByDiseaseRecord(int diseaseRecordId) async {
    final result = await db.query(
      'SELECT $_cols FROM treatment_schedules '
      'WHERE disease_record_id = @id ORDER BY created_at DESC LIMIT 1',
      substitutionValues: {'id': diseaseRecordId},
    );
    if (result.isEmpty) return null;
    return TreatmentSchedule.fromDb(result.first);
  }

  // ── GET BY ID ────────────────────────────────────────────────
  Future<TreatmentSchedule?> getById(int id) async {
    final result = await db.query(
      'SELECT $_cols FROM treatment_schedules WHERE id = @id',
      substitutionValues: {'id': id},
    );
    if (result.isEmpty) return null;
    return TreatmentSchedule.fromDb(result.first);
  }

  // ── GET BY FIELD ─────────────────────────────────────────────
  Future<List<TreatmentSchedule>> getByField(int fieldId) async {
    final result = await db.query(
      'SELECT $_cols FROM treatment_schedules '
      'WHERE field_id = @fId ORDER BY created_at DESC',
      substitutionValues: {'fId': fieldId},
    );
    return result.map(TreatmentSchedule.fromDb).toList();
  }

  // ── UPDATE STATUS ────────────────────────────────────────────
  Future<void> updateStatus(int id, String status) async {
    await db.query(
      'UPDATE treatment_schedules SET status=@s, updated_at=NOW() WHERE id=@id',
      substitutionValues: {'id': id, 's': status},
    );
  }
}