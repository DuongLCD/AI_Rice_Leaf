class TreatmentSchedule {
  final int id;
  final int diseaseRecordId;
  final int fieldId;
  final String diseaseName;
  final String? growthStage;
  final int? month;
  final String? previousTreatment;
  final String? extraNotes;
  final List<Map<String, dynamic>> riskTimeline;
  final List<Map<String, dynamic>> scheduleData;
  final String status;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const TreatmentSchedule({
    required this.id,
    required this.diseaseRecordId,
    required this.fieldId,
    required this.diseaseName,
    this.growthStage,
    this.month,
    this.previousTreatment,
    this.extraNotes,
    required this.riskTimeline,
    required this.scheduleData,
    this.status = 'active',
    required this.createdAt,
    this.updatedAt,
  });

  factory TreatmentSchedule.fromDb(List<dynamic> row) {
    List<Map<String, dynamic>> _parseJsonb(dynamic raw) {
      if (raw == null) return [];
      if (raw is List) return raw.cast<Map<String, dynamic>>();
      return [];
    }

    return TreatmentSchedule(
      id:                row[0] as int,
      diseaseRecordId:   row[1] as int,
      fieldId:           row[2] as int,
      diseaseName:       row[3] as String,
      growthStage:       row[4] as String?,
      month:             row[5] as int?,
      previousTreatment: row[6] as String?,
      extraNotes:        row[7] as String?,
      riskTimeline:      _parseJsonb(row[8]),
      scheduleData:      _parseJsonb(row[9]),
      status:            row[10] as String? ?? 'active',
      createdAt:         row[11] as DateTime,
      updatedAt:         row[12] as DateTime?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id':                id,
    'diseaseRecordId':   diseaseRecordId,
    'fieldId':           fieldId,
    'diseaseName':       diseaseName,
    'growthStage':       growthStage,
    'month':             month,
    'previousTreatment': previousTreatment,
    'extraNotes':        extraNotes,
    'riskTimeline':      riskTimeline,
    'scheduleData':      scheduleData,
    'status':            status,
    'createdAt':         createdAt.toIso8601String(),
    'updatedAt':         updatedAt?.toIso8601String(),
  };
}