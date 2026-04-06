class AppUser {
  final int id;
  final String email;
  final String? name;
  final String role;
  final String provider;
  final DateTime? createdAt;
  final DateTime? lastLogin;

  AppUser({
    required this.id,
    required this.email,
    this.name,
    required this.role,
    required this.provider,
    this.createdAt,
    this.lastLogin,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'],
      email: json['email'],
      name: json['name'],
      role: json['role'],
      provider: json['provider'],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
      lastLogin: json['lastLogin'] != null
          ? DateTime.parse(json['lastLogin'])
          : null,
    );
  }
}
