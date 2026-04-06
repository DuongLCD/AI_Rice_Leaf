class DiseaseRecord {
  final int id;
  final int fieldId;
  final String imageUrl;
  final String diseaseName;
  final double confidence;

  final String? advice; // lời khuyên từ AI
  final String status;  // active | recovered | incorrect

  final DateTime createdAt;
  final DateTime? updatedAt;

  DiseaseRecord({
    required this.id,
    required this.fieldId,
    required this.imageUrl,
    required this.diseaseName,
    required this.confidence,
    this.advice,
    this.status = "active",
    required this.createdAt,
    this.updatedAt,
  });

  factory DiseaseRecord.fromDb(List<dynamic> row) {
    return DiseaseRecord(
      id: row[0],
      fieldId: row[1],
      imageUrl: row[2],
      diseaseName: row[3],
      confidence: (row[4] as num).toDouble(),
      advice: row[5],
      status: row[6],
      createdAt: row[7],
      updatedAt: row[8],
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "fieldId": fieldId,
        "imageUrl": imageUrl,
        "diseaseName": diseaseName,
        "confidence": confidence,
        "advice": advice,
        "status": status,
        "createdAt": createdAt.toIso8601String(),
        "updatedAt": updatedAt?.toIso8601String(),
      };
}