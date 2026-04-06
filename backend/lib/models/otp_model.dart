class OtpModel {
  final int? id;
  final String email;
  final String otpCode;
  final String type; // register | forgot_password
  final DateTime expiresAt;
  final bool isUsed;
  final DateTime? createdAt;

  OtpModel({
    this.id,
    required this.email,
    required this.otpCode,
    required this.type,
    required this.expiresAt,
    this.isUsed = false,
    this.createdAt,
  });

  /// Dùng cho SELECT từ PostgreSQL
  factory OtpModel.fromDb(List<dynamic> row) {
    return OtpModel(
      id: row[0] as int,
      email: row[1] as String,
      otpCode: row[2] as String,
      type: row[3] as String,
      expiresAt: row[4] as DateTime,
      isUsed: row[5] as bool,
      createdAt: row[6] as DateTime?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'type': type,
        'expiresAt': expiresAt.toIso8601String(),
        'isUsed': isUsed,
        'createdAt': createdAt?.toIso8601String(),
      };
}