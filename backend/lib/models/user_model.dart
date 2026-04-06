class UserModel {
  final int? id;
  final String name;
  final String email;
  final String? phone;
  final String passwordHash;
  final String provider;
  final String role;
  final DateTime? createdAt;
  final DateTime? lastLogin;

  UserModel({
    this.id,
    required this.name,
    required this.email,
    this.phone,
    required this.passwordHash,
    this.provider = 'local',
    this.role = 'user',
    this.createdAt,
    this.lastLogin,
  });

  /// Dùng cho SELECT từ PostgreSQL
  factory UserModel.fromDb(List<dynamic> row) {
    return UserModel(
      id: row[0] as int,
      name: row[1] as String,
      email: row[2] as String,
      phone: row[3] as String?,
      passwordHash: row[4] as String,
      provider: row[5] as String,
      role: row[6] as String,
      createdAt: row[7] as DateTime?,
      lastLogin: row[8] as DateTime?,
    );
  }

  /// Trả về cho client (KHÔNG BAO GIỜ trả password)
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'provider': provider,
        'role': role,
        'createdAt': createdAt?.toIso8601String(),
        'lastLogin': lastLogin?.toIso8601String(),
      };
}
