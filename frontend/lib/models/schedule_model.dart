// lib/models/schedule_model.dart  (Flutter — CLIENT SIDE)

class ScheduleModel {
  final int    id;
  final int    diseaseRecordId;
  final int    fieldId;
  final String diseaseName;
  final String? growthStage;
  final int?   month;
  final String? previousTreatment;
  final List<RiskDay>     riskTimeline;
  final List<ScheduleDay> scheduleData;
  final String   status;
  final DateTime createdAt;

  const ScheduleModel({
    required this.id,
    required this.diseaseRecordId,
    required this.fieldId,
    required this.diseaseName,
    this.growthStage,
    this.month,
    this.previousTreatment,
    required this.riskTimeline,
    required this.scheduleData,
    required this.status,
    required this.createdAt,
  });

  factory ScheduleModel.fromJson(Map<String, dynamic> json) {
    final rawTimeline = json['riskTimeline'] as List? ?? [];
    final rawSchedule = json['scheduleData'] as List? ?? [];

    return ScheduleModel(
      id:                json['id'] as int,
      diseaseRecordId:   json['diseaseRecordId'] as int,
      fieldId:           json['fieldId'] as int,
      diseaseName:       json['diseaseName'] as String,
      growthStage:       json['growthStage'] as String?,
      month:             json['month'] as int?,
      previousTreatment: json['previousTreatment'] as String?,
      riskTimeline: rawTimeline
          .map((e) => RiskDay.fromJson(e as Map<String, dynamic>))
          .toList(),
      scheduleData: rawSchedule
          .map((e) => ScheduleDay.fromJson(e as Map<String, dynamic>))
          .toList(),
      status:    json['status'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

class RiskDay {
  final int    day;
  final String date;
  final double score;
  final String riskLevel;

  const RiskDay({
    required this.day,
    required this.date,
    required this.score,
    required this.riskLevel,
  });

  factory RiskDay.fromJson(Map<String, dynamic> json) => RiskDay(
        day:       json['day'] as int,
        date:      json['date'] as String? ?? '',
        score:     (json['score'] as num).toDouble(),
        riskLevel: json['risk_level'] as String? ?? 'Thấp',
      );

  int get colorValue {
    switch (riskLevel) {
      case 'Cao':        return 0xFFE24B4A;
      case 'Trung bình': return 0xFFEF9F27;
      default:           return 0xFF639922;
    }
  }
}

class ScheduleDay {
  final int    day;
  final String title;
  final String action;
  final String? note;

  const ScheduleDay({
    required this.day,
    required this.title,
    required this.action,
    this.note,
  });

  factory ScheduleDay.fromJson(Map<String, dynamic> json) {
    // FIX LỖI 3: Groq trả "null" string thay vì JSON null
    // Filter bỏ chuỗi "null", "undefined", "" để UI không hiển thị
    String? _cleanNote(dynamic raw) {
      if (raw == null) return null;
      final s = raw.toString().trim().toLowerCase();
      if (s == 'null' || s == 'undefined' || s.isEmpty) return null;
      return raw.toString().trim();
    }

    return ScheduleDay(
      day:    json['day'] as int,
      title:  json['title'] as String,
      action: json['action'] as String,
      note:   _cleanNote(json['note']),
    );
  }
}