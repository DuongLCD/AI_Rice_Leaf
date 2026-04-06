import 'dart:convert';
import 'package:shelf/shelf.dart';
import '../repositories/field_repository.dart';

class FieldController {
  final FieldRepository repository;

  FieldController(this.repository);

  // ================= GET FIELDS BY USER =================
  Future<Response> getFieldsByUser(
      Request request, String userIdParam) async {
    final userId = int.tryParse(userIdParam);

    if (userId == null) {
      return Response(
        400,
        body: jsonEncode({"message": "userId must be integer"}),
        headers: {'Content-Type': 'application/json'},
      );
    }

    final fields = await repository.getAllByUser(userId);

    return Response.ok(
      jsonEncode({
        "data": fields.map((f) => f.toJson()).toList(),
      }),
      headers: {'Content-Type': 'application/json'},
    );
  }

  // ================= GET BY ID =================
  Future<Response> getById(Request request, String idParam) async {
    final id = int.tryParse(idParam);

    if (id == null) {
      return Response(400,
          body: jsonEncode({"message": "Invalid id"}));
    }

    final field = await repository.getById(id);

    if (field == null) {
      return Response(404,
          body: jsonEncode({"message": "Field not found"}));
    }

    return Response.ok(
      jsonEncode({"data": field.toJson()}),
      headers: {'Content-Type': 'application/json'},
    );
  }

  // ================= CREATE =================
  Future<Response> createField(Request request) async {
    try {
      final body = await request.readAsString();
      final data = jsonDecode(body);

      if (data['userId'] == null || data['name'] == null) {
        return Response.badRequest(
          body: jsonEncode({'message': 'userId and name required'}),
          headers: {'Content-Type': 'application/json'},
        );
      }

      final userId = data['userId'] as int;
      final name = data['name'] as String;
      final area = data['area'] != null
          ? (data['area'] as num).toDouble()
          : null;
      final note = data['note'] as String?;

      final field = await repository.create(
        userId: userId,
        name: name,
        area: area,
        note: note,
      );

      return Response(
        201,
        body: jsonEncode({'data': field.toJson()}),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'error': e.toString()}),
        headers: {'Content-Type': 'application/json'},
      );
    }
  }

  // ================= UPDATE =================
  Future<Response> updateField(
      Request request, String idParam) async {
    final id = int.tryParse(idParam);
    if (id == null) {
      return Response.badRequest(
        body: jsonEncode({'message': 'Invalid field id'}),
        headers: {'Content-Type': 'application/json'},
      );
    }

    final body = await request.readAsString();
    final data = jsonDecode(body);

    // xác thực userId luôn có trong body, hoặc lấy từ token
    if (data['userId'] == null || data['name'] == null) {
      return Response.badRequest(
        body: jsonEncode({'message': 'Missing userId or name'}),
        headers: {'Content-Type': 'application/json'},
      );
    }

    final userId = data['userId'] as int;
    final name = data['name'] as String;
    final area = data['area'] != null ? (data['area'] as num).toDouble() : null;
    final note = data['note'] as String?;

    await repository.update(
      id: id,
      userId: userId,
      name: name,
      area: area,
      note: note,
    );

    return Response.ok(jsonEncode({'message': 'Updated'}), headers: {
      'Content-Type': 'application/json',
    });
  }

  // ================= DELETE =================
  Future<Response> deleteField(
      Request request, String idParam) async {
    final id = int.tryParse(idParam);
    if (id == null) {
      return Response.badRequest(
        body: jsonEncode({'message': 'Invalid field id'}),
        headers: {'Content-Type': 'application/json'},
      );
    }

    try {
      final body = await request.readAsString();
      if (body.isEmpty) {
        return Response.badRequest(
          body: jsonEncode({'message': 'Request body required'}),
          headers: {'Content-Type': 'application/json'},
        );
      }

      final data = jsonDecode(body);
      if (data['userId'] == null) {
        return Response.badRequest(
          body: jsonEncode({'message': 'Missing userId'}),
          headers: {'Content-Type': 'application/json'},
        );
      }
      final userId = data['userId'] as int;

      await repository.delete(id, userId);

      return Response.ok(jsonEncode({'message': 'Deleted'}),
          headers: {'Content-Type': 'application/json'});
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'error': e.toString()}),
        headers: {'Content-Type': 'application/json'},
      );
    }
  }
}