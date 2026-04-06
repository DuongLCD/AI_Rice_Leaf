import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/schedule_model.dart';

class ScheduleService {
  final http.Client _client = http.Client();

  // ── Tạo lịch trình mới ──────────────────────────────────────
  Future<ScheduleModel> createSchedule({
    required String token,
    required int diseaseRecordId,
    required int fieldId,
    required String diseaseName,
    required double confidence,
    required String status,
    required double lat,
    required double lon,
    String? growthStage,
    int? month,
    String? previousTreatment,
    String? extraNotes,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/diseases/schedules'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'diseaseRecordId':   diseaseRecordId,
        'fieldId':           fieldId,
        'diseaseName':       diseaseName,
        'confidence':        confidence,
        'status':            status,
        'lat':               lat,
        'lon':               lon,
        'growthStage':       growthStage,
        'month':             month,
        'previousTreatment': previousTreatment,
        'extraNotes':        extraNotes,
      }),
    );

    if (response.statusCode != 201) {
      throw Exception('Tạo lịch thất bại: ${response.body}');
    }

    final data = jsonDecode(utf8.decode(response.bodyBytes));
    return ScheduleModel.fromJson(data['data']);
  }

  // ── Lấy lịch theo diseaseRecordId ───────────────────────────
  Future<ScheduleModel?> getByDiseaseRecord({
    required String token,
    required int diseaseRecordId,
  }) async {
    final response = await _client.get(
      Uri.parse(
          '${ApiConfig.baseUrl}/diseases/schedules/disease/$diseaseRecordId'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw Exception('Lỗi lấy lịch: ${response.body}');
    }

    final data = jsonDecode(utf8.decode(response.bodyBytes));
    return ScheduleModel.fromJson(data['data']);
  }

  void dispose() => _client.close();
}

