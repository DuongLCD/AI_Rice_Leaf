import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/disease_record_model.dart';

class DiseaseService {
  final http.Client _client = http.Client();

  // ================= GET BY FIELD =================
  Future<List<DiseaseRecordModel>> getByField(int fieldId) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/diseases/field/$fieldId'),
    );
    if (response.statusCode != 200) {
      throw Exception("Failed to fetch diseases: ${response.body}");
    }
    final data = jsonDecode(response.body);
    final List list = data["data"];
    return list.map((e) => DiseaseRecordModel.fromJson(e)).toList();
  }

  // ================= PREDICT DISEASE =================
  Future<Map<String, dynamic>> predictDisease(File imageFile) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.baseUrl}/diseases/predict'),
    );
    request.files.add(
      await http.MultipartFile.fromPath('file', imageFile.path),
    );
    final response = await request.send();
    final resBody = await response.stream.bytesToString();
    if (response.statusCode != 200) {
      throw Exception("Predict failed: $resBody");
    }
    return jsonDecode(resBody);
  }

  // ================= CREATE RECORD =================
  Future<DiseaseRecordModel> createRecord({
    required int fieldId,
    required String imageUrl,
    required String diseaseName,
    required double confidence,
    String? advice,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/diseases'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "fieldId": fieldId,
        "imageUrl": imageUrl,
        "diseaseName": diseaseName,
        "confidence": confidence,
        "advice": advice,
      }),
    );
    if (response.statusCode != 201) {
      throw Exception("Create record failed: ${response.body}");
    }
    final data = jsonDecode(response.body);
    return DiseaseRecordModel.fromJson(data["data"]);
  }

  // ================= UPLOAD IMAGE =================
  Future<String> uploadImage(File imageFile) async {
    final request = http.MultipartRequest(
      "POST",
      Uri.parse("${ApiConfig.baseUrl}/upload"),
    );
    request.files.add(
      await http.MultipartFile.fromPath("image", imageFile.path),
    );
    final response = await request.send();
    if (response.statusCode != 200) {
      throw Exception("Upload image failed");
    }
    final responseBody = await response.stream.bytesToString();
    final data = jsonDecode(responseBody);
    return data["imageUrl"];
  }

  // ================= UPDATE STATUS =================
  Future<void> updateStatus({
    required int recordId,
    required String status,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConfig.baseUrl}/diseases/$recordId/status'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({"status": status}),
    );
    if (response.statusCode != 200) {
      throw Exception("Update status failed: ${response.body}");
    }
  }

  // ================= CẢNH BÁO TÁI PHÁT =================
  /// Gọi trước khi lưu record mới.
  /// Trả về null nếu không phải tái phát.
  /// Trả về RelapseInfo nếu ruộng đã từng recovered bệnh này.
  Future<RelapseInfo?> checkRelapse({
    required int fieldId,
    required String diseaseName,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/diseases/relapse-check')
        .replace(queryParameters: {
      'fieldId': fieldId.toString(),
      'diseaseName': diseaseName,
    });

    final response = await _client.get(uri);
    if (response.statusCode != 200) return null;

    final data = jsonDecode(response.body);
    if (data['isRelapse'] != true) return null;

    return RelapseInfo(
      lastRecord: DiseaseRecordModel.fromJson(data['lastRecord']),
      daysSinceRecovered: data['daysSinceRecovered'] as int,
    );
  }

  // ================= THEO DÕI TIẾN ĐỘ PHỤC HỒI =================
  /// Gọi khi scan lại ruộng đang có bệnh active.
  /// So sánh confidence mới với lần scan trước → improving/worsening/stable/new.
  Future<TrendInfo> checkTrend({
    required int fieldId,
    required String diseaseName,
    required double currentConfidence,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/diseases/trend')
        .replace(queryParameters: {
      'fieldId': fieldId.toString(),
      'diseaseName': diseaseName,
      'currentConfidence': currentConfidence.toString(),
    });

    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      return TrendInfo(trend: 'new', previousConfidence: null, delta: null);
    }

    final data = jsonDecode(response.body);
    return TrendInfo(
      trend: data['trend'] as String,
      previousConfidence: (data['previousConfidence'] as num?)?.toDouble(),
      delta: (data['delta'] as num?)?.toDouble(),
      daysSinceLastScan: data['daysSinceLastScan'] as int?,
    );
  }

  // ================= DELETE =================
  Future<void> deleteRecord(int recordId) async {
    final response = await _client.delete(
      Uri.parse('${ApiConfig.baseUrl}/diseases/$recordId'),
    );
    if (response.statusCode != 200) {
      throw Exception("Delete record failed");
    }
  }

  // ================= WEATHER RISK =================
  Future<Map<String, dynamic>> predictWeatherRisk({
    required double lat,
    required double lon,
    required String token,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/diseases/weather-risk'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'lat': lat, 'lon': lon}),
    );
    if (response.statusCode != 200) {
      throw Exception('Weather risk error: ${response.statusCode}');
    }
    return jsonDecode(response.body);
  }

  void dispose() => _client.close();
}

// ─── Data classes cho 2 tính năng mới ───────────────────────────────────────

class RelapseInfo {
  final DiseaseRecordModel lastRecord;
  final int daysSinceRecovered;

  const RelapseInfo({
    required this.lastRecord,
    required this.daysSinceRecovered,
  });
}

class TrendInfo {
  /// 'improving' | 'worsening' | 'stable' | 'new'
  final String trend;
  final double? previousConfidence;
  final double? delta;
  final int? daysSinceLastScan;

  const TrendInfo({
    required this.trend,
    required this.previousConfidence,
    required this.delta,
    this.daysSinceLastScan,
  });

  /// Widget-ready: icon + màu để hiển thị trên UI
  String get icon {
    switch (trend) {
      case 'improving': return '↓';
      case 'worsening': return '↑';
      case 'stable':    return '→';
      default:          return '';
    }
  }

  String get label {
    switch (trend) {
      case 'improving': return 'Đang thuyên giảm';
      case 'worsening': return 'Đang nặng hơn';
      case 'stable':    return 'Ổn định';
      default:          return 'Lần đầu phát hiện';
    }
  }
}