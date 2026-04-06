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

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'name': name,
        'area': area,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
      };
}