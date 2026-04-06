class DiseaseRecordModel {
  final int id;
  final int fieldId;
  final String imageUrl;
  final String diseaseName;
  final double confidence;

  /// AI Advice
  final String? advice;

  /// active | recovered | incorrect
  final String status;

  final DateTime createdAt;
  final DateTime? updatedAt;

  DiseaseRecordModel({
    required this.id,
    required this.fieldId,
    required this.imageUrl,
    required this.diseaseName,
    required this.confidence,
    required this.status,
    this.advice,
    required this.createdAt,
    this.updatedAt,
  });

  factory DiseaseRecordModel.fromJson(Map<String, dynamic> json) {
    return DiseaseRecordModel(
      id: json['id'],
      fieldId: json['fieldId'],
      imageUrl: json['imageUrl'] ?? '',
      diseaseName: json['diseaseName'] ?? '',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] ?? 'active',
      advice: json['advice'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "fieldId": fieldId,
      "imageUrl": imageUrl,
      "diseaseName": diseaseName,
      "confidence": confidence,
      "status": status,
      "advice": advice,
      "createdAt": createdAt.toIso8601String(),
      "updatedAt": updatedAt?.toIso8601String(),
    };
  }

  DiseaseRecordModel copyWith({
    String? status,
    String? advice,
  }) {
    return DiseaseRecordModel(
      id: id,
      fieldId: fieldId,
      imageUrl: imageUrl,
      diseaseName: diseaseName,
      confidence: confidence,
      status: status ?? this.status,
      advice: advice ?? this.advice,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}