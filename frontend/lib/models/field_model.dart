class FieldModel {
  final int id;
  final int userId;
  final String name;
  final double? area;
  final String? note;
  final DateTime createdAt;

  FieldModel({
    required this.id,
    required this.userId,
    required this.name,
    this.area,
    this.note,
    required this.createdAt,
  });

  factory FieldModel.fromJson(Map<String, dynamic> json) {
    return FieldModel(
      id: json['id'],
      userId: json['userId'],
      name: json['name'] ?? '',
      area: json['area'] != null
          ? (json['area'] as num).toDouble()
          : null,
      note: json['note'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

   Map<String, dynamic> toJson() {
    return {
      "id": id,
      "userId": userId,
      "name": name,
      "area": area,
      "note": note,
      "createdAt": createdAt.toIso8601String(),
    };
  }
}