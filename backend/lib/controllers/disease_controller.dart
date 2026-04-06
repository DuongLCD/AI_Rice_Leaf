import 'dart:convert';
import 'package:backend/services/ai_service.dart';
import 'package:dotenv/dotenv.dart';
import 'package:shelf/shelf.dart';
import 'package:intl/intl.dart';
import '../repositories/disease_record_repository.dart';
import '../repositories/disease_threshold_repository.dart';
import '../repositories/disease_risk_log_repository.dart';
import '../services/disease_service.dart';
import '../services/open_meteo_service.dart';
import '../services/disease_risk_service.dart';
import '../repositories/user_repository.dart';
import '../models/disease_record_model.dart';

class DiseaseController {
  final DiseaseRecordRepository recordRepository;
  final DiseaseThresholdRepository thresholdRepository;
  final DiseaseRiskLogRepository riskLogRepository;
  final OpenMeteoService weatherService;  // Open-Meteo: free, 7 ngày
  final DiseaseRiskService riskService;
  final UserRepository userRepo;
  final DiseaseService diseaseService;
  final env = DotEnv()..load();

  DiseaseController({
    required this.recordRepository,
    required this.thresholdRepository,
    required this.riskLogRepository,
    required this.weatherService,
    required this.riskService,
    required this.userRepo,
    required this.diseaseService,
  });

  // ================= GET BY FIELD =================
  Future<Response> getByField(Request request, String fieldIdParam) async {
    final fieldId = int.tryParse(fieldIdParam);
    if (fieldId == null) {
      return Response.badRequest(
          body: jsonEncode({'message': 'fieldId phải là số nguyên'}));
    }
    try {
      final records = await recordRepository.getByField(fieldId);
      return Response.ok(
        jsonEncode({'data': records.map((e) => e.toJson()).toList()}),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e) {
      print('Error getByField: $e');
      return Response.internalServerError(
          body: jsonEncode({'message': 'Lỗi hệ thống'}));
    }
  }

  // ================= SAVE DISEASE RECORD =================
  Future<Response> create(Request request) async {
    try {
      final body = await request.readAsString();
      final data = jsonDecode(body);

      final fieldId    = data['fieldId']    as int?;
      final imageUrl   = data['imageUrl']   as String?;
      final diseaseName = data['diseaseName'] as String?;
      final confidence  = (data['confidence'] as num?)?.toDouble();
      final advice      = data['advice']    as String?;

      if (fieldId == null || imageUrl == null ||
          diseaseName == null || confidence == null) {
        return Response.badRequest(
          body: jsonEncode({
            'message': 'Thiếu fieldId, imageUrl, diseaseName hoặc confidence'
          }),
          headers: {'Content-Type': 'application/json'},
        );
      }

      final record = await diseaseService.processScan(
        fieldId:     fieldId,
        imageUrl:    imageUrl,
        diseaseName: diseaseName,
        confidence:  confidence,
        advice:      advice,
      );

      return Response(
        201,
        body: jsonEncode({'data': record.toJson()}),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e) {
      print('Error create disease record: $e');
      return Response.internalServerError(
        body: jsonEncode({'message': 'Lỗi lưu bản ghi: ${e.toString()}'}),
        headers: {'Content-Type': 'application/json'},
      );
    }
  }

  // ================= UPDATE STATUS =================
  Future<Response> updateStatus(Request request, String id) async {
    try {
      final recordId = int.parse(id);
      final body     = await request.readAsString();
      final data     = jsonDecode(body);
      final status   = data['status'];

      if (status == null) {
        return Response.badRequest(
          body: jsonEncode({'error': 'Missing status'}),
          headers: {'Content-Type': 'application/json'},
        );
      }

      await diseaseService.updateStatus(recordId, status);

      return Response.ok(
        jsonEncode({'message': 'Status updated'}),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'error': e.toString()}),
        headers: {'Content-Type': 'application/json'},
      );
    }
  }

  // ================= PREDICT WEATHER RISK =================
  Future<Response> predictWeatherRisk(Request request) async {
    try {
      final body = await request.readAsString();
      if (body.isEmpty) {
        return Response.badRequest(
            body: jsonEncode({'message': 'Body rỗng'}));
      }

      final data = jsonDecode(body);
      final lat  = data['lat'] as double?;
      final lon  = data['lon'] as double?;

      if (lat == null || lon == null) {
        return Response.badRequest(
            body: jsonEncode({'message': 'Thiếu lat hoặc lon'}));
      }

      final weatherData = await weatherService.fetchWeather(lat, lon);
      final thresholds  = await thresholdRepository.getAllThresholds();
      final riskResult  = riskService.computeRisk(weatherData, thresholds);

      final userId = request.context['user_id'] as int?;
      if (userId != null) {
        await riskLogRepository.createRiskLog(
          userId:   userId,
          lat:      lat,
          lon:      lon,
          riskData: riskResult,
        );
      }

      final topDiseases  = riskResult['top_diseases'] as List<dynamic>? ?? [];
      final healthyEntry = riskResult['healthy'] as Map<String, dynamic>?;
      final current      = weatherData['current'] ?? {};
      final temp     = current['temp_c']     ?? 'không xác định';
      final humidity = current['humidity']   ?? 'không xác định';
      final precip   = current['precip_mm']  ?? 'không xác định';
      final cloud    = current['cloud']      ?? 'không xác định';
      final wind     = current['wind_kph']   ?? 'không xác định';

      if (topDiseases.isNotEmpty) {
        final diseasesStr = topDiseases.map((d) {
          return '${d['vietnamese_name']} (${d['risk_level']}, Score: ${d['score']?.toStringAsFixed(1)})';
        }).join('\n- ');
        final diseasePrompt = '''
        Bạn là chuyên gia nông nghiệp về bệnh hại lúa tại Việt Nam.
        Dựa trên điều kiện thời tiết hiện tại, hảy đưa ra lời khuyên **phòng ngừa và chăm sóc** cho từng bệnh sau.
        Trình bày bằng tiếng Việt, rõ ràng, theo từng bệnh. Không đề cập thuốc hóa học.
        **Điều kiện thời tiết**: Nhiệt độ $temp°C, Độ ẩm $humidity%, Mưa $precip mm, Mây $cloud%, Gió $wind km/h
        **Danh sách bệnh**: - $diseasesStr
        Trả lời ngắn gọn, mỗi bệnh không quá 200 từ.
        ''';
        try {
          riskResult['advice'] =
              await AiService.generateAdvice(diseasePrompt);
        } catch (e) {
          print('AiService disease advice error: $e');
          riskResult['advice'] = 'Chức năng tạo lời khuyên đang gặp sự cố.';
        }
      } else {
        riskResult['advice'] = null;
      }

      if (healthyEntry != null) {
        final healthyPrompt = '''
        Bạn là chuyên gia nông nghiệp lúa tại Việt Nam.
        Lúa đang phát triển khỏe trong điều kiện: Nhiệt độ $temp°C, Độ ẩm $humidity%, Mưa $precip mm.
        Hảy đưa ra lời khuyên chăm sóc cụ thể để duy trì và tăng cường sức khỏe của lúa.
        Tập trung: bón phân cân đối, tưới tiêu hợp lý, phòng ngừa sự cố trước khi xảy ra.
        Không đề cập thuốc hóa học. Ngắn gọn, không quá 200 từ.
        ''';
        try {
          riskResult['healthy_advice'] =
              await AiService.generateAdvice(healthyPrompt);
        } catch (e) {
          print('AiService healthy advice error: $e');
          riskResult['healthy_advice'] =
              'Hảy duy trì chăm sóc đều đặn: bón phân, tưới tiêu hợp lý và theo dõi ruộng thường xuyên.';
        }
      }

      return Response.ok(
        jsonEncode(riskResult),
        headers: {'Content-Type': 'application/json; charset=utf-8'},
      );
    } catch (e, stack) {
      print('Lỗi predict weather risk: $e\n$stack');
      return Response(
        500,
        body: jsonEncode(
            {'message': 'Lỗi dự đoán nguy cơ: ${e.toString()}'}),
        headers: {'Content-Type': 'application/json'},
      );
    }
  }

  // ================= GET DISEASE ADVICE =================
  Future<Response> getDiseaseAdvice(Request request) async {
    try {
      final bodyBytes = await request.read().expand((i) => i).toList();
      final body      = utf8.decode(bodyBytes, allowMalformed: true);

      if (body.isEmpty) {
        return Response.badRequest(
            body: jsonEncode({'message': 'Body rỗng'}));
      }

      final data        = jsonDecode(body);
      final diseaseName = data['diseaseName'] as String?;
      final confidence  = (data['confidence'] as num?)?.toDouble();
      final imageUrl    = data['imageUrl']    as String?;

      if (diseaseName == null || confidence == null) {
        return Response.badRequest(
            body: jsonEncode(
                {'message': 'Thiếu diseaseName hoặc confidence'}));
      }

      final confidencePercent = (confidence * 100).toStringAsFixed(1);
      final prompt = '''
      Bạn là chuyên gia bệnh hại cây lúa tại Việt Nam.

      Tên bệnh: $diseaseName
      Độ tin cậy: $confidencePercent %

      Hãy đưa ra:
      1. Mô tả bệnh
      2. Nguyên nhân
      3. Cách xử lý
      4. Cách phòng ngừa

      Viết bằng tiếng Việt dễ hiểu cho nông dân.
      Không nêu tên thuốc hóa học.
      Mỗi mục tối đa 80 từ.
      Tổng câu trả lời không quá 250 từ.
      Trình bày ngắn gọn dạng gạch đầu dòng.
      ''';

      String advice;
      try {
        advice = await AiService.generateAdvice(prompt);
      } catch (e) {
        advice = 'Không thể tạo lời khuyên lúc này.';
      }

      return Response.ok(
        jsonEncode({
          'disease_name': diseaseName,
          'confidence':   confidence,
          'image_url':    imageUrl,
          'advice':       advice,
        }),
        headers: {'Content-Type': 'application/json; charset=utf-8'},
      );
    } catch (e, stack) {
      print('Lỗi getDiseaseAdvice: $e\n$stack');
      return Response(
        500,
        body: jsonEncode({'message': 'Lỗi tạo lời khuyên'}),
        headers: {'Content-Type': 'application/json'},
      );
    }
  }

  // ================= LỊCH SỬ BỆNH HẠI =================
  Future<Response> getDiseaseHistory(Request request) async {
    try {
      final userId = request.context['user_id'] as int?;
    if (userId == null) {
      return Response(401,
          body: jsonEncode({'message': 'Chưa đăng nhập'}));
    }
      final fieldIdStr      = request.url.queryParameters['fieldId'];
      final fromDate        = request.url.queryParameters['from'];
      final toDate          = request.url.queryParameters['to'];
      final limitStr        = request.url.queryParameters['limit'];
      final diseaseNamesStr = request.url.queryParameters['disease_name'];

      final fieldId     = fieldIdStr != null ? int.tryParse(fieldIdStr) : null;
      final limit       = int.tryParse(limitStr ?? '50') ?? 50;
      final diseaseNames = diseaseNamesStr != null && diseaseNamesStr.isNotEmpty
          ? diseaseNamesStr.split(',')
          : null;

      final records = await recordRepository.getHistory(
        userId:       userId,
        fieldId:      fieldId,
        fromDate:     fromDate,
        toDate:       toDate,
        limit:        limit,
        diseaseNames: diseaseNames,
      );

      final groupedByDay = <String, int>{};
      for (final record in records) {
        final key = DateFormat('yyyy-MM-dd').format(record.createdAt);
        groupedByDay[key] = (groupedByDay[key] ?? 0) + 1;
      }

      return Response.ok(
        jsonEncode({
          'records':        records.map((e) => e.toJson()).toList(),
          'grouped_by_day': groupedByDay,
          'total':          records.length,
        }),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e, stack) {
      print('Error getDiseaseHistory: $e\n$stack');
      return Response.internalServerError(
          body: jsonEncode(
              {'message': 'Lỗi lấy lịch sử bệnh: $e'}));
    }
  }

  // ================= SO SÁNH GIỮA CÁC RUỘNG =================
  Future<Response> getFieldSummary(Request request) async {
    try {
      final fieldIdsStr = request.url.queryParameters['fieldIds'];
      if (fieldIdsStr == null || fieldIdsStr.isEmpty) {
        return Response.badRequest(
          body: jsonEncode(
              {'message': 'Thiếu fieldIds (vd: ?fieldIds=1,2,3)'}),
          headers: {'Content-Type': 'application/json'},
        );
      }

      final fieldIds = fieldIdsStr
          .split(',')
          .map((s) => int.tryParse(s.trim()))
          .whereType<int>()
          .toList();

      if (fieldIds.isEmpty) {
        return Response.badRequest(
          body: jsonEncode({'message': 'fieldIds không hợp lệ'}),
          headers: {'Content-Type': 'application/json'},
        );
      }

      final summary = await recordRepository.getSummaryByFields(fieldIds);

      return Response.ok(
        jsonEncode({'data': summary}),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e) {
      print('Error getFieldSummary: $e');
      return Response.internalServerError(
        body: jsonEncode(
            {'message': 'Lỗi lấy summary: ${e.toString()}'}),
        headers: {'Content-Type': 'application/json'},
      );
    }
  }

  // ================= CẢNH BÁO TÁI PHÁT =================
  // GET /diseases/relapse-check?fieldId=x&diseaseName=y
  Future<Response> checkRelapse(Request request) async {
    try {
      final fieldIdStr  = request.url.queryParameters['fieldId'];
      final diseaseName = request.url.queryParameters['diseaseName'];

      final fieldId = int.tryParse(fieldIdStr ?? '');
      if (fieldId == null || diseaseName == null || diseaseName.isEmpty) {
        return Response.badRequest(
          body: jsonEncode(
              {'message': 'Thiếu fieldId hoặc diseaseName'}),
          headers: {'Content-Type': 'application/json'},
        );
      }

      final lastRecovered = await recordRepository.getLastRecovered(
        fieldId:     fieldId,
        diseaseName: diseaseName,
      );

      if (lastRecovered == null) {
        return Response.ok(
          jsonEncode({'isRelapse': false}),
          headers: {'Content-Type': 'application/json'},
        );
      }

      // FIX: COALESCE xử lý ở repository — đây chỉ tính ngày
      final daysSince = DateTime.now()
          .difference(lastRecovered.updatedAt ?? lastRecovered.createdAt)
          .inDays;

      return Response.ok(
        jsonEncode({
          'isRelapse':           true,
          'lastRecord':          lastRecovered.toJson(),
          'daysSinceRecovered':  daysSince,
        }),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e) {
      print('Error checkRelapse: $e');
      return Response.internalServerError(
          body: jsonEncode({'message': 'Lỗi kiểm tra tái phát'}));
    }
  }

  // ================= THEO DÕI TIẾN ĐỘ PHỤC HỒI =================
  // GET /diseases/trend?fieldId=x&diseaseName=y&currentConfidence=z
  Future<Response> checkTrend(Request request) async {
    try {
      final fieldIdStr           = request.url.queryParameters['fieldId'];
      final diseaseName          = request.url.queryParameters['diseaseName'];
      final currentConfidenceStr = request.url.queryParameters['currentConfidence'];

      final fieldId           = int.tryParse(fieldIdStr ?? '');
      final currentConfidence = double.tryParse(currentConfidenceStr ?? '');

      if (fieldId == null || diseaseName == null || currentConfidence == null) {
        return Response.badRequest(
          body: jsonEncode({
            'message': 'Thiếu fieldId, diseaseName hoặc currentConfidence'
          }),
          headers: {'Content-Type': 'application/json'},
        );
      }

      // Bước 1: Thử tìm record 'active' (đang điều trị lần này)
      DiseaseRecord? reference =
          await recordRepository.getLatestActive(
        fieldId:     fieldId,
        diseaseName: diseaseName,
      );

      // FIX: Nếu không có 'active' (tái phát — bệnh cũ đã 'recovered')
      // → dùng getLatestAny để lấy record gần nhất (active hoặc recovered)
      // → tính delta so với lần điều trị trước để hiển thị xu hướng đúng
      reference ??= await recordRepository.getLatestAny(
        fieldId:     fieldId,
        diseaseName: diseaseName,
      );

      if (reference == null) {
        // Lần đầu tiên phát hiện bệnh này tại ruộng này
        return Response.ok(
          jsonEncode({'trend': 'new', 'previousConfidence': null}),
          headers: {'Content-Type': 'application/json'},
        );
      }

      final previousConfidence = reference.confidence;
      final delta              = currentConfidence - previousConfidence;

      // Ngưỡng ±0.05 (5%) coi là stable
      String trend;
      if (delta < -0.05) {
        trend = 'improving'; // confidence giảm → bệnh đang thuyên giảm
      } else if (delta > 0.05) {
        trend = 'worsening'; // confidence tăng → bệnh đang nặng hơn
      } else {
        trend = 'stable';
      }

      return Response.ok(
        jsonEncode({
          'trend':              trend,
          'previousConfidence': previousConfidence,
          'currentConfidence':  currentConfidence,
          'delta':              double.parse(delta.toStringAsFixed(4)),
          'daysSinceLastScan':  DateTime.now()
              .difference(reference.createdAt)
              .inDays,
        }),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e) {
      print('Error checkTrend: $e');
      return Response.internalServerError(
          body: jsonEncode({'message': 'Lỗi kiểm tra tiến độ'}));
    }
  }

  // ================= LỊCH SỬ NGUY CƠ THỜI TIẾT =================
  Future<Response> getRiskHistory(Request request) async {
    try {
      final userId = request.context['user_id'] as int?;
      if (userId == null) {
        return Response(401,
            body: jsonEncode({'message': 'Chưa đăng nhập'}));
      }

      final fromDate     = request.url.queryParameters['from'];
      final toDate       = request.url.queryParameters['to'];
      final limitStr     = request.url.queryParameters['limit'];
      final riskLevelStr = request.url.queryParameters['risk_level'];

      final limit      = int.tryParse(limitStr ?? '50') ?? 50;
      final riskLevels = riskLevelStr != null && riskLevelStr.isNotEmpty
          ? riskLevelStr.split(',')
          : null;

      final logs = await riskLogRepository.getHistory(
        userId:     userId,
        fromDate:   fromDate,
        toDate:     toDate,
        limit:      limit,
        riskLevels: riskLevels,
      );

      final riskCount = {'Cao': 0, 'Trung bình': 0, 'Thấp': 0};
      final history = logs.map((log) {
        final topDiseases  = log.riskData['top_diseases'] as List<dynamic>? ?? [];
        final healthyEntry = log.riskData['healthy'] as Map<String, dynamic>?;

        final highestRisk = topDiseases.isNotEmpty
            ? (topDiseases.reduce((a, b) =>
                    (a['score'] as num) > (b['score'] as num) ? a : b)[
                'risk_level'] as String? ??
                'Thấp')
            : 'Thấp';

        riskCount[highestRisk] = (riskCount[highestRisk] ?? 0) + 1;

        return {
          'recorded_at':  log.recordedAt.toIso8601String(),
          'highest_risk': highestRisk,
          'top_diseases': topDiseases,
          'healthy':      healthyEntry,
          'message':      log.riskData['message'] as String?,
        };
      }).toList();

      return Response.ok(
        jsonEncode({
          'history':    history,
          'risk_count': riskCount,
          'total':      history.length,
        }),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e, stack) {
      print('Error getRiskHistory: $e\n$stack');
      return Response.internalServerError(
          body: jsonEncode(
              {'message': 'Lỗi lấy lịch sử nguy cơ: $e'}));
    }
  }
}