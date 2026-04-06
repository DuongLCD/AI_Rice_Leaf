import 'package:postgres/postgres.dart';
import '../models/field_model.dart';

class FieldRepository {
  final PostgreSQLConnection db;

  FieldRepository(this.db);

  // ================= GET ALL BY USER =================
  Future<List<FieldModel>> getAllByUser(int userId) async {
    final results = await db.query(
      '''
      SELECT id, user_id, name, area, note, created_at
      FROM fields
      WHERE user_id = @userId
      ORDER BY created_at DESC
      ''',
      substitutionValues: {'userId': userId},
    );

    return results.map((row) {
      return FieldModel(
        id: row[0] as int,
        userId: row[1] as int,
        name: row[2] as String,
        area: row[3] as double?,
        note: row[4] as String?,
        createdAt: row[5] as DateTime,
      );
    }).toList();
  }

  // ================= CREATE =================
  Future<FieldModel> create({
    required int userId,
    required String name,
    double? area,
    String? note,
  }) async {
    final result = await db.query(
      '''
      INSERT INTO fields (user_id, name, area, note)
      VALUES (@userId, @name, @area, @note)
      RETURNING id, user_id, name, area, note, created_at
      ''',
      substitutionValues: {
        'userId': userId,
        'name': name,
        'area': area,
        'note': note,
      },
    );

    final row = result.first;
    return FieldModel(
      id: row[0] as int,
      userId: row[1] as int,
      name: row[2] as String,
      area: row[3] != null ? (row[3] as num).toDouble() : null,
      note: row[4] as String?,
      createdAt: row[5] as DateTime,
    );
  }

  // ================= GET BY ID =================
Future<FieldModel?> getById(int id) async {
  final result = await db.query(
    '''
    SELECT id, user_id, name, area, note, created_at
    FROM fields
    WHERE id = @id
    ''',
    substitutionValues: {'id': id},
  );

  if (result.isEmpty) return null;

  final row = result.first;

  return FieldModel(
    id: row[0] as int,
    userId: row[1] as int,
    name: row[2] as String,
    area: row[3] as double?,
    note: row[4] as String?,
    createdAt: row[5] as DateTime,
  );
}

  // ================= UPDATE =================
  Future<void> update({
    required int id,
    required int userId,
    required String name,
    double? area,
    String? note,
  }) async {
    await db.query(
      '''
      UPDATE fields
      SET name = @name,
          area = @area,
          note = @note
      WHERE id = @id AND user_id = @userId
      ''',
      substitutionValues: {
        'id': id,
        'userId': userId,
        'name': name,
        'area': area,
        'note': note,
      },
    );
  }

  // ================= DELETE =================
  Future<void> delete(int id, int userId) async {
    await db.query(
      '''
      DELETE FROM fields
      WHERE id = @id AND user_id = @userId
      ''',
      substitutionValues: {
        'id': id,
        'userId': userId,
      },
    );
  }
}