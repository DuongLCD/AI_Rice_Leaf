import 'dart:convert';
import 'package:shelf/shelf.dart';
import '../repositories/schedule_repository.dart';
import '../services/schedule_service.dart';

class ScheduleController {
  final ScheduleService scheduleService;
  final ScheduleRepository scheduleRepo;

  ScheduleController({
    required this.scheduleService,
    required this.scheduleRepo,
  });

  // ── POST /diseases/schedules ─────────────────────────────────
  // Không có path param → Handler bình thường, không lỗi
  Future<Response> create(Request request) async {
    try {
      final body = jsonDecode(await request.readAsString())
          as Map<String, dynamic>;

      final diseaseRecordId = body['diseaseRecordId'] as int?;
      final fieldId         = body['fieldId'] as int?;
      final diseaseName     = body['diseaseName'] as String?;
      final confidence      = (body['confidence'] as num?)?.toDouble();
      final status          = body['status'] as String?;
      final lat             = (body['lat'] as num?)?.toDouble();
      final lon             = (body['lon'] as num?)?.toDouble();

      if (diseaseRecordId == null || fieldId == null ||
          diseaseName == null || confidence == null ||
          status == null || lat == null || lon == null) {
        return Response.badRequest(
          body: jsonEncode({'message':
              'Thiếu: diseaseRecordId, fieldId, diseaseName, confidence, status, lat, lon'}),
          headers: {'Content-Type': 'application/json'},
        );
      }

      final schedule = await scheduleService.createSchedule(
        diseaseRecordId:   diseaseRecordId,
        fieldId:           fieldId,
        diseaseName:       diseaseName,
        confidence:        confidence,
        status:            status,
        lat:               lat,
        lon:               lon,
        growthStage:       body['growthStage'] as String?,
        month:             body['month'] as int?,
        previousTreatment: body['previousTreatment'] as String?,
        extraNotes:        body['extraNotes'] as String?,
      );

      return Response(
        201,
        body: jsonEncode({'data': schedule.toJson()}),
        headers: {'Content-Type': 'application/json; charset=utf-8'},
      );
    } catch (e, st) {
      print('ScheduleController.create error: $e\n$st');
      return Response.internalServerError(
        body: jsonEncode({'message': 'Lỗi tạo lịch: $e'}),
        headers: {'Content-Type': 'application/json'},
      );
    }
  }

  // ── GET /diseases/schedules/<id> ─────────────────────────────
  // Tên param phải khớp CHÍNH XÁC với <id> trong route pattern
  Future<Response> getById(Request request, String id) async {
    try {
      final scheduleId = int.tryParse(id);
      if (scheduleId == null) return _bad('id không hợp lệ');

      final s = await scheduleRepo.getById(scheduleId);
      if (s == null) {
        return Response.notFound(
          jsonEncode({'message': 'Không tìm thấy lịch'}),
          headers: {'Content-Type': 'application/json'},
        );
      }
      return _ok(s.toJson());
    } catch (e) {
      return _err(e);
    }
  }

  // ── GET /diseases/schedules/disease/<diseaseRecordId> ────────
  // Tên param phải khớp CHÍNH XÁC với <diseaseRecordId> trong route pattern
  Future<Response> getByDiseaseRecord(
      Request request, String diseaseRecordId) async {
    try {
      final id = int.tryParse(diseaseRecordId);
      if (id == null) return _bad('diseaseRecordId không hợp lệ');

      final s = await scheduleRepo.getByDiseaseRecord(id);
      if (s == null) {
        return Response.notFound(
          jsonEncode({'message': 'Chưa có lịch trình'}),
          headers: {'Content-Type': 'application/json'},
        );
      }
      return _ok(s.toJson());
    } catch (e) {
      return _err(e);
    }
  }

  // ── Helpers ──────────────────────────────────────────────────
  Response _ok(Map<String, dynamic> data) => Response.ok(
        jsonEncode({'data': data}),
        headers: {'Content-Type': 'application/json; charset=utf-8'},
      );

  Response _bad(String msg) => Response.badRequest(
        body: jsonEncode({'message': msg}),
        headers: {'Content-Type': 'application/json'},
      );

  Response _err(Object e) => Response.internalServerError(
        body: jsonEncode({'message': 'Lỗi: $e'}),
        headers: {'Content-Type': 'application/json'},
      );
}