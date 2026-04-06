import 'package:postgres/postgres.dart';
import '../models/user_model.dart';

class UserRepository {
  final PostgreSQLConnection db;

  UserRepository(this.db);

  Future<UserModel?> findByEmail(String email) async {
    final result = await db.query(
      'SELECT * FROM users WHERE email = @email',
      substitutionValues: {'email': email},
    );

    if (result.isEmpty) return null;
    return UserModel.fromDb(result.first);
  }

  Future<UserModel?> findById(int id) async {
  final result = await db.query(
    'SELECT * FROM users WHERE id = @id',
    substitutionValues: {'id': id},
  );

  if (result.isEmpty) return null;
  return UserModel.fromDb(result.first);
}


  Future<UserModel> create(UserModel user) async {
    final result = await db.query(
      '''
      INSERT INTO users (name,email, phone, password_hash, provider, role)
      VALUES (@name,@email, @phone, @password, @provider, @role)
      RETURNING *
      ''',
      substitutionValues: {
        'name' : user.name,
        'email': user.email,
        'phone': user.phone,
        'password': user.passwordHash,
        'provider': user.provider,
        'role': user.role,
      },
    );

    return UserModel.fromDb(result.first);
  }

  Future<void> updatePassword(
  String email,
  String newPasswordHash,
  ) async {
  await db.query(
    '''
    UPDATE users
    SET password_hash = @password
    WHERE email = @email
    ''',
    substitutionValues: {
      'email': email,
      'password': newPasswordHash,
    },
  );
  }

  Future<void> updateLastLogin(int id) async {
    await db.query(
      'UPDATE users SET last_login = NOW() WHERE id = @id',
      substitutionValues: {'id': id},
    );
  }
}
