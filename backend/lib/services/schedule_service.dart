// ════════════════════════════════════════════════════════════
// BACKEND — lib/services/schedule_service.dart
// ════════════════════════════════════════════════════════════
import 'dart:convert';
import 'package:backend/services/ai_service.dart';

import '../models/schedule_model.dart';
import '../models/disease_threshold_model.dart';
import '../repositories/schedule_repository.dart';
import '../repositories/disease_threshold_repository.dart';
import '../services/open_meteo_service.dart';
import '../services/disease_risk_service.dart';

class ScheduleService {
  final ScheduleRepository         scheduleRepo;
  final OpenMeteoService           weatherService;
  final DiseaseRiskService         riskService;
  final DiseaseThresholdRepository thresholdRepo;

  static const _stageNames = {
    'ma':       'Mạ (0–15 ngày)',
    'de_nhanh': 'Đẻ nhánh (15–45 ngày)',
    'lam_dong': 'Làm đòng (45–60 ngày)',
    'tro_bong': 'Trỗ bông (60–75 ngày)',
    'chin':     'Chín (75–90+ ngày)',
  };

  ScheduleService({
    required this.scheduleRepo,
    required this.weatherService,
    required this.riskService,
    required this.thresholdRepo,
  });

  Future<TreatmentSchedule> createSchedule({
    required int    diseaseRecordId,
    required int    fieldId,
    required String diseaseName,
    required double confidence,
    required String status,
    required double lat,
    required double lon,
    String? growthStage,
    int?    month,
    String? previousTreatment,
    String? extraNotes,
  }) async {
    final weatherJson  = await weatherService.fetchWeather(lat, lon, days: 7);
    final riskTimeline = await _computeRiskTimeline(
      weatherJson: weatherJson,
      diseaseName: diseaseName,
    );
    final scheduleData = await _generateSchedule(
      diseaseName:       diseaseName,
      confidence:        confidence,
      status:            status,
      growthStage:       growthStage,
      month:             month,
      previousTreatment: previousTreatment,
      extraNotes:        extraNotes,
      riskTimeline:      riskTimeline,
    );
    return scheduleRepo.create(
      diseaseRecordId:   diseaseRecordId,
      fieldId:           fieldId,
      diseaseName:       diseaseName,
      growthStage:       growthStage,
      month:             month,
      previousTreatment: previousTreatment,
      extraNotes:        extraNotes,
      riskTimeline:      riskTimeline,
      scheduleData:      scheduleData,
    );
  }

  // ── Risk timeline ─────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> _computeRiskTimeline({
    required Map<String, dynamic> weatherJson,
    required String               diseaseName,
  }) async {
    final thresholds = await thresholdRepo.getAllThresholds();

    print('[ScheduleService] Tìm threshold cho "$diseaseName"');
    final threshold = _findThreshold(thresholds, diseaseName);

    if (threshold == null) {
      print('[ScheduleService] ❌ Không match → fallback timeline');
      return _fallbackTimeline();
    }
    print('[ScheduleService] ✓ Matched: "${threshold.datasetName}"');

    final forecastDays = weatherJson['forecast']['forecastday'] as List;

    return forecastDays.asMap().entries.map((entry) {
      final idx     = entry.key;
      final dayJson = entry.value as Map<String, dynamic>;
      final wrapped = _wrapSingleDay(dayJson);

      final result = riskService.computeRisk(wrapped, [threshold]);

      // ── FIX: Đọc score trực tiếp từ 'all_risks' thay vì 'top_diseases' ──
      // Vấn đề cũ:
      //   top_diseases chỉ chứa bệnh có level != 'Thấp'
      //   → khi score < 0.35 (level=Thấp), topList rỗng
      //   → fallback về healthy score → null → 0.0
      //
      // Fix: computeRisk trả thêm 'all_risks' chứa tất cả bệnh kể cả Thấp
      // → đọc score của đúng bệnh đang xét
      final allRisks = result['all_risks'] as List? ?? [];
      final diseaseEntry = allRisks.isNotEmpty
          ? allRisks.first as Map<String, dynamic>
          : null;

      final score = diseaseEntry != null
          ? (diseaseEntry['score'] as double)
          : 0.0;
      final level = diseaseEntry != null
          ? (diseaseEntry['risk_level'] as String)
          : 'Thấp';

      print('[ScheduleService] N${idx+1} ${dayJson['date']}: '
            'score=$score level=$level');

      return {
        'day':        idx + 1,
        'date':       dayJson['date'] as String,
        'score':      double.parse(score.toStringAsFixed(3)),
        'risk_level': level,
      };
    }).toList();
  }

  // ── Wrap single day ───────────────────────────────────────────────────
  Map<String, dynamic> _wrapSingleDay(Map<String, dynamic> dayForecast) {
    final dayData = dayForecast['day']   as Map<String, dynamic>;
    final astro   = dayForecast['astro'] as Map<String, dynamic>?;

    final rawHours = dayForecast['hour'];
    final List hours = (rawHours is List && rawHours.isNotEmpty)
        ? rawHours
        : _generateSyntheticHours(dayData);

    final double avgCloud = _computeAvgCloud(hours, dayData);

    return {
      'current': {
        'temp_c':    dayData['avgtemp_c'],
        'humidity':  dayData['avghumidity'],
        'precip_mm': dayData['totalprecip_mm'],
        'cloud':     avgCloud.round(),
        'wind_kph':  dayData['maxwind_kph'] ?? 0,
      },
      'forecast': {
        'forecastday': [
          {
            'date':  dayForecast['date'],
            'day':   dayData,
            'astro': astro ?? {'sunrise': '06:00 AM', 'sunset': '06:00 PM'},
            'hour':  hours,
          }
        ],
      },
    };
  }

  List<Map<String, dynamic>> _generateSyntheticHours(
      Map<String, dynamic> dayData) {
    double s(dynamic v) {
      if (v == null) return 0.0;
      if (v is double) return v;
      if (v is int)    return v.toDouble();
      return double.tryParse(v.toString()) ?? 0.0;
    }
    final avgHum  = s(dayData['avghumidity']);
    final totalPr = s(dayData['totalprecip_mm']);
    final avgTemp = s(dayData['avgtemp_c']);
    final prPerHr = totalPr / 24.0;

    return List.generate(24, (h) {
      final offset = h <= 7  ?  8.0
                   : h <= 10 ?  3.0
                   : h <= 16 ? -8.0
                   : h <= 19 ? -3.0
                   :            5.0;
      return {
        'humidity':  (avgHum + offset).clamp(0.0, 100.0).round(),
        'precip_mm': double.parse(prPerHr.toStringAsFixed(3)),
        'temp_c':    avgTemp,
        'cloud':     50,
      };
    });
  }

  double _computeAvgCloud(List hours, Map<String, dynamic> dayData) {
    if (hours.isNotEmpty) {
      final total = hours.fold<double>(0.0, (sum, h) {
        final c = h['cloud'];
        if (c == null)   return sum;
        if (c is int)    return sum + c;
        if (c is double) return sum + c;
        return sum + (double.tryParse(c.toString()) ?? 0);
      });
      return total / hours.length;
    }
    double s(dynamic v) => v == null ? 0.0
        : v is double ? v : v is int ? v.toDouble()
        : double.tryParse(v.toString()) ?? 0.0;
    return ((s(dayData['avghumidity']) - 40) * 1.5).clamp(0.0, 100.0);
  }

  DiseaseThreshold? _findThreshold(
      List<DiseaseThreshold> thresholds, String diseaseName) {
    final q = diseaseName.toLowerCase().trim();
    try { return thresholds.firstWhere((t) => t.datasetName.toLowerCase() == q); }
    catch (_) {}
    try {
      return thresholds.firstWhere((t) =>
          t.datasetName.toLowerCase().contains(q) ||
          q.contains(t.datasetName.toLowerCase()));
    } catch (_) {}
    try {
      return thresholds.firstWhere((t) =>
          t.vietnameseName.toLowerCase().contains(q) ||
          q.contains(t.vietnameseName.toLowerCase()));
    } catch (_) {}
    return null;
  }

  List<Map<String, dynamic>> _fallbackTimeline() =>
      List.generate(7, (i) => {
        'day': i + 1, 'date': '', 'score': 0.0, 'risk_level': 'Thấp',
      });

  // ── Groq ──────────────────────────────────────────────────────────────
  // ── Schedule generation ───────────────────────────────────────────────────
//
// Logic lịch điều trị 7 ngày:
//
//  Với mỗi ngày trong riskTimeline, hệ thống xác định "ngày hành động thực"
//  dựa theo vị trí ngày nguy cơ cao/trung bình:
//
//  • Nguy cơ CAO/TRUNG BÌNH ở N1–N3  →  hành động mạnh NGAY ngày đó
//  • Nguy cơ CAO/TRUNG BÌNH ở N4–N7  →  kích hoạt cảnh báo sớm 2 ngày trước,
//                                         và hành động mạnh lặp lại đúng ngày đó
//
//  Kết quả: AI nhận được timeline đã có nhãn [CẢNH BÁO SỚM], [CAN THIỆP],
//  [TIẾP THEO CAO], [XANH]... và hiểu rõ context từng ngày để sinh action
//  CỤ THỂ, KHÁC NHAU mỗi ngày.

Future<List<Map<String, dynamic>>> _generateSchedule({
  required String diseaseName,
  required double confidence,
  required String status,
  String? growthStage,
  int?    month,
  String? previousTreatment,
  String? extraNotes,
  List<Map<String, dynamic>>? riskTimeline,
}) async {
  final pct       = (confidence * 100).toStringAsFixed(1);
  final isRelapse = status == 'recovered';
  final stageName = _stageNames[growthStage] ?? growthStage ?? 'Không rõ';
  final timeline  = riskTimeline ?? [];

  // ── Bước 1: Đánh dấu ngày nào cần cảnh báo sớm ─────────────────────────
  // Tập hợp index ngày (0-based) có nguy cơ Cao/Trung bình ở vị trí N4–N7
  final highDays = <int>{};
  for (int i = 0; i < timeline.length; i++) {
    final lv = timeline[i]['risk_level'] as String? ?? 'Thấp';
    if (lv == 'Cao' || lv == 'Trung bình') {
      highDays.add(i); // i = 0-based day index
    }
  }

  // Ngày cần cảnh báo sớm: 2 ngày trước ngày nguy cơ ở N4–N7 (index 3–6)
  // Chỉ thêm nếu ngày cảnh báo đó chưa phải là ngày nguy cơ tự thân
  final earlyWarnDays = <int, int>{}; // earlyWarnDays[warn_day_index] = target_day_index
  for (final di in highDays) {
    if (di >= 3) {                          // N4 = index 3 trở đi
      final warnDay = di - 2;
      if (!highDays.contains(warnDay)) {   // tránh ghi đè ngày đã là nguy cơ
        // Chỉ lưu nếu chưa có warn cho ngày đó (lấy target nguy cơ cao nhất)
        if (!earlyWarnDays.containsKey(warnDay)) {
          earlyWarnDays[warnDay] = di;
        } else {
          // Nếu đã có, ưu tiên target có risk level cao hơn
          final existTarget = earlyWarnDays[warnDay]!;
          final existLv = timeline[existTarget]['risk_level'] as String;
          final newLv   = timeline[di]['risk_level'] as String;
          if (newLv == 'Cao' && existLv != 'Cao') {
            earlyWarnDays[warnDay] = di;
          }
        }
      }
    }
  }

  // ── Bước 2: Build riskSummary chi tiết cho từng ngày ────────────────────
  final dayLines = <String>[];
  for (int i = 0; i < timeline.length; i++) {
    final r   = timeline[i];
    final lv  = r['risk_level'] as String? ?? 'Thấp';
    final sc  = r['score']      as num?    ?? 0;
    final day = r['day']        as int?    ?? (i + 1);
    final dt  = r['date']       as String? ?? '';

    // Chỉ số thời tiết ngày đó (nếu có trong timeline)
    final temp  = r['temp_c']            != null ? '${r['temp_c']}°C'       : null;
    final hum   = r['humidity_pct']      != null ? '${r['humidity_pct']}%'  : null;
    final rain  = r['rainfall_mm']       != null ? '${r['rainfall_mm']}mm'  : null;
    final sun   = r['sunlight_h']        != null ? '${r['sunlight_h']}h nắng' : null;
    final lwh   = r['leaf_wetness_hours']!= null ? '${r['leaf_wetness_hours']}h ướt lá' : null;

    final weatherParts = [temp, hum, rain, sun, lwh].whereType<String>().toList();
    final weatherStr = weatherParts.isNotEmpty
        ? '  Thời tiết: ${weatherParts.join(', ')}'
        : '';

    final tag = lv == 'Cao'        ? '[ĐỎ - NGUY HIỂM]'
              : lv == 'Trung bình' ? '[CAM - NGUY CƠ]'
              :                      '[XANH - AN TOÀN]';

    // Xác định nhãn ngữ nghĩa cho ngày này
    String semanticLabel;
    if (lv == 'Cao' || lv == 'Trung bình') {
      if (day <= 3) {
        // Nguy cơ ở N1-N3: can thiệp ngay
        semanticLabel = lv == 'Cao'
            ? '⚠ CAN THIỆP KHẨN NGAY HÔM NAY'
            : '⚠ XỬ LÝ TÍCH CỰC NGAY HÔM NAY';
      } else {
        // Nguy cơ ở N4-N7: đây là ngày bùng phát đã được cảnh báo trước
        final warnDay = day - 2;
        semanticLabel = lv == 'Cao'
            ? '🔴 NGÀY BÙNG PHÁT CAO — Tăng cường can thiệp (đã chuẩn bị từ N$warnDay)'
            : '🟠 NGÀY NGUY CƠ TRUNG BÌNH — Can thiệp theo kế hoạch (đã chuẩn bị từ N$warnDay)';
      }
    } else if (earlyWarnDays.containsKey(i)) {
      // Đây là ngày cảnh báo sớm cho một ngày bùng phát trong tương lai
      final targetDay = earlyWarnDays[i]!;
      final targetLv  = timeline[targetDay]['risk_level'] as String;
      final targetDayNum = (timeline[targetDay]['day'] as int?) ?? (targetDay + 1);
      semanticLabel = targetLv == 'Cao'
          ? '🟡 CẢNH BÁO SỚM — Ngày ${targetDayNum} sắp có nguy cơ ĐỎ, chuẩn bị phòng thủ mạnh ngay hôm nay'
          : '🟡 CẢNH BÁO SỚM — Ngày ${targetDayNum} sắp có nguy cơ CAM, bắt đầu phòng ngừa hôm nay';
    } else {
      semanticLabel = '✅ THEO DÕI THÔNG THƯỜNG';
    }

    dayLines.add(
      'N$day ($dt): $lv $tag | score=${sc.toStringAsFixed(2)}\n'
      '  → $semanticLabel'
      '${weatherStr.isNotEmpty ? "\n$weatherStr" : ""}',
    );
  }

  final riskSummary = dayLines.isNotEmpty
      ? dayLines.join('\n\n')
      : 'Không có dữ liệu dự báo thời tiết.';

  // ── Bước 3: Xây dựng chỉ dẫn hành động theo cấu trúc ngày ──────────────
  // Mô tả rõ logic ngày sớm → ngày bùng phát để AI hiểu và không lặp lại
  final structureHints = _buildStructureHints(timeline, earlyWarnDays, highDays);

  // ── Bước 4: Xây dựng ghi chú tái phát ──────────────────────────────────
  final relapseNote = isRelapse
      ? '⚠ QUAN TRỌNG — ĐÂY LÀ TÁI PHÁT:\n'
        '  - TUYỆT ĐỐI không dùng lại nhóm thuốc/biện pháp đã dùng lần trước.\n'
        '  - Chuyển sang cơ chế tác động khác hoàn toàn.\n'
        '  - Biện pháp lần trước: ${previousTreatment ?? "Không có thông tin"}'
      : 'Điều trị lần trước: ${previousTreatment ?? "Không có"}';

  // ── Bước 5: Tạo prompt chuyên nghiệp ────────────────────────────────────
  final prompt = '''
Bạn là chuyên gia bảo vệ thực vật lúa Việt Nam, 20 năm thực chiến tại ĐBSCL và đồng bằng Bắc Bộ.

═══ THÔNG TIN BỆNH ═══
• Tên bệnh    : $diseaseName
• Độ tin cậy  : $pct%
• Trạng thái  : ${isRelapse ? "TÁI PHÁT ⚠" : "Đang điều trị"}
• Giai đoạn   : $stageName
• Tháng hiện tại: ${month != null ? "Tháng $month" : "Chưa xác định"}
${extraNotes != null ? "• Ghi chú thêm: $extraNotes" : ""}

$relapseNote

═══ DỰ BÁO NGUY CƠ 7 NGÀY (CÓ CHỈ SỐ THỜI TIẾT) ═══
$riskSummary

═══ LOGIC LẬP LỊCH BẮT BUỘC ═══
$structureHints

═══ YÊU CẦU TẠO LỊCH ═══
1. Tạo đúng 7 hành động, mỗi ngày KHÁC NHAU hoàn toàn — KHÔNG lặp lại title.
2. Với ngày [ĐỎ]/[CAM] ở N1–N3: đưa ra biện pháp can thiệp TRỰC TIẾP, MẠNH ngay ngày đó.
3. Với ngày [CẢNH BÁO SỚM]: hành động CHUẨN BỊ + PHÒNG THỦ trước (tăng phun phòng, kiểm tra kỹ, vệ sinh ruộng...).
4. Với ngày bùng phát [ĐỎ]/[CAM] ở N4–N7: hành động can thiệp THÊM LẦN NỮA nhưng ở mức độ cao hơn ngày cảnh báo sớm.
5. Ngày [XANH] bình thường: theo dõi nhẹ, phòng ngừa cơ bản.
6. Sử dụng chỉ số thời tiết (nhiệt độ, độ ẩm, lượng mưa, giờ ướt lá) trong từng ngày để biện minh cho hành động đó.
7. Không đề cập tên thuốc hóa học cụ thể.
8. Mỗi "action" dài 2–3 câu, cụ thể cho nông dân thực hiện được.
9. "note": ghi lưu ý đặc biệt nếu có (tái phát, thời tiết bất thường, giai đoạn nhạy cảm...), null nếu không.

CHỈ trả về JSON array, KHÔNG có text nào khác, KHÔNG có markdown, KHÔNG có giải thích.

Format (đúng 7 phần tử):
[{"day":1,"title":"...","action":"...","note":"..."},{"day":2,"title":"...","action":"...","note":null},{"day":3,"title":"...","action":"...","note":null},{"day":4,"title":"...","action":"...","note":null},{"day":5,"title":"...","action":"...","note":null},{"day":6,"title":"...","action":"...","note":null},{"day":7,"title":"...","action":"...","note":null}]''';

  // ── Bước 6: Gọi AI và parse ──────────────────────────────────────────────
  try {
    final raw = await AiService.generateAdvice(prompt);

    print('========== AI RAW RESPONSE ==========');
    print(raw);
    print('=====================================');

    final clean = raw
        .replaceAll(RegExp(r'```json', caseSensitive: false), '')
        .replaceAll(RegExp(r'```'), '')
        .trim();

    final startIdx = clean.indexOf('[');
    final endIdx   = clean.lastIndexOf(']');

    if (startIdx == -1 || endIdx == -1 || endIdx <= startIdx) {
      print('Không tìm thấy JSON array! raw=$clean');
      throw FormatException('Không tìm thấy JSON array');
    }

    final jsonStr = clean.substring(startIdx, endIdx + 1);
    final parsed  = jsonDecode(jsonStr) as List;

    print('Parse thành công: ${parsed.length} ngày');

    if (parsed.length != 7) {
      print('AI trả ${parsed.length} ngày → fallback');
      return _fallbackSchedule(timeline);
    }

    return parsed.cast<Map<String, dynamic>>();
  } catch (e) {
    print('_generateSchedule error: $e');
    return _fallbackSchedule(timeline);
  }
}

// ── Helper: tạo chỉ dẫn cấu trúc ngày cho AI ───────────────────────────────
String _buildStructureHints(
  List<Map<String, dynamic>> timeline,
  Map<int, int> earlyWarnDays,
  Set<int> highDays,
) {
  if (timeline.isEmpty) {
    return 'Không có dữ liệu dự báo — sử dụng lịch phòng ngừa thông thường 7 ngày.';
  }

  final lines = <String>[];

  // Nhóm mô tả theo từng loại ngày
  final immediateHighDays = highDays.where((i) => i < 3).toList()..sort();
  final futureHighDays    = highDays.where((i) => i >= 3).toList()..sort();
  final warnDays          = earlyWarnDays.keys.toList()..sort();

  if (immediateHighDays.isNotEmpty) {
    final dayNums = immediateHighDays.map((i) {
      final lv = timeline[i]['risk_level'] as String;
      return 'N${i+1} ($lv)';
    }).join(', ');
    lines.add('• CAN THIỆP NGAY: $dayNums — hành động mạnh không chờ đợi.');
  }

  if (warnDays.isNotEmpty) {
    for (final wi in warnDays) {
      final ti    = earlyWarnDays[wi]!;
      final wNum  = wi + 1;
      final tNum  = (timeline[ti]['day'] as int?) ?? (ti + 1);
      final tLv   = timeline[ti]['risk_level'] as String;
      lines.add('• N$wNum = CẢNH BÁO SỚM → chuẩn bị cho N$tNum ($tLv sắp đến).');
    }
  }

  if (futureHighDays.isNotEmpty) {
    for (final di in futureHighDays) {
      final dayNum = (timeline[di]['day'] as int?) ?? (di + 1);
      final lv     = timeline[di]['risk_level'] as String;
      final warnDay = di - 2;
      lines.add('• N$dayNum = BÙNG PHÁT $lv — can thiệp mạnh (tiếp nối từ N$warnDay).');
    }
  }

  if (lines.isEmpty) {
    lines.add('• Tất cả 7 ngày nguy cơ thấp — lịch phòng ngừa và theo dõi nhẹ.');
  }

  // Thêm lưu ý về thời tiết nếu có ngày đặc biệt
  final weatherNotes = <String>[];
  for (int i = 0; i < timeline.length; i++) {
    final r    = timeline[i];
    final lwh  = r['leaf_wetness_hours'] as num?;
    final rain = r['rainfall_mm']        as num?;
    final hum  = r['humidity_pct']       as num?;
    final dayNum = (r['day'] as int?) ?? (i + 1);
    if (lwh != null && lwh >= 10)   weatherNotes.add('N$dayNum: ướt lá ${lwh}h — môi trường bùng phát lý tưởng.');
    else if (rain != null && rain >= 30) weatherNotes.add('N$dayNum: mưa ${rain}mm — nguy cơ lây lan qua nước.');
    else if (hum  != null && hum  >= 90) weatherNotes.add('N$dayNum: độ ẩm ${hum}% — điều kiện thuận bệnh cao.');
  }
  if (weatherNotes.isNotEmpty) {
    lines.add('\nĐiều kiện thời tiết đáng chú ý:');
    lines.addAll(weatherNotes.map((n) => '  $n'));
  }

  return lines.join('\n');
}

// ── Fallback schedule ─────────────────────────────────────────────────────────
List<Map<String, dynamic>> _fallbackSchedule(
    List<Map<String, dynamic>> timeline) {
  // Tính toán ngày cảnh báo sớm tương tự logic chính
  final highDays = <int>{};
  for (int i = 0; i < timeline.length; i++) {
    final lv = timeline[i]['risk_level'] as String? ?? 'Thấp';
    if (lv == 'Cao' || lv == 'Trung bình') highDays.add(i);
  }
  final earlyWarnSet = <int>{};
  for (final di in highDays) {
    if (di >= 3 && !highDays.contains(di - 2)) earlyWarnSet.add(di - 2);
  }

  return List.generate(7, (i) {
    final lv      = i < timeline.length ? (timeline[i]['risk_level'] as String? ?? 'Thấp') : 'Thấp';
    final isHigh  = lv == 'Cao';
    final isMid   = lv == 'Trung bình';
    final isWarn  = earlyWarnSet.contains(i);
    final isImmediate = (isHigh || isMid) && i < 3;
    final isFuture    = (isHigh || isMid) && i >= 3;

    String title, action;
    if (isImmediate) {
      title  = isHigh ? 'Can thiệp khẩn cấp ngay' : 'Xử lý tích cực hôm nay';
      action = isHigh
          ? 'Nguy cơ cao xuất hiện ngay hôm nay: kiểm tra toàn bộ ruộng, xử lý mạnh các ổ bệnh, tăng cường phun phòng diện rộng.'
          : 'Nguy cơ trung bình ngay hôm nay: kiểm tra 30–50% diện tích, xử lý vùng bị ảnh hưởng, phun phòng khu vực lân cận.';
    } else if (isWarn) {
      final targetI   = earlyWarnSet.contains(i) ? i + 2 : i;
      final targetLv  = targetI < timeline.length ? (timeline[targetI]['risk_level'] as String? ?? '') : '';
      title  = targetLv == 'Cao' ? 'Chuẩn bị ứng phó nguy cơ cao' : 'Phòng thủ trước nguy cơ';
      action = 'Trong 2 ngày tới dự báo nguy cơ tăng cao: tăng cường phun thuốc phòng ngừa, vệ sinh ruộng, kiểm tra hệ thống tưới tiêu để sẵn sàng ứng phó nhanh.';
    } else if (isFuture) {
      title  = isHigh ? 'Tăng cường can thiệp đã chuẩn bị' : 'Can thiệp theo kế hoạch';
      action = isHigh
          ? 'Ngày bùng phát nguy cơ cao đã dự báo: thực hiện can thiệp mạnh toàn diện, kiểm tra hiệu quả từ các biện pháp 2 ngày trước, xử lý bổ sung nếu cần.'
          : 'Ngày nguy cơ đã dự báo: can thiệp theo kế hoạch, đánh giá hiệu quả phòng thủ từ 2 ngày trước, điều chỉnh biện pháp nếu bệnh vẫn tiến triển.';
    } else {
      title  = 'Theo dõi và phòng ngừa cơ bản';
      action = 'Nguy cơ thấp: quan sát tổng thể ruộng, ghi nhận bất thường, duy trì chế độ chăm sóc thông thường.';
    }

    return {
      'day':    i + 1,
      'title':  title,
      'action': action,
      'note':   null,
    };
  });
}
}