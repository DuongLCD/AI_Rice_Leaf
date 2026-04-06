import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/field_model.dart';

class FieldService {
  final http.Client _client = http.Client();

  // ================= GET ALL FIELDS BY USER =================
  Future<List<FieldModel>> fetchFields(int userId) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/fields/user/$userId'),
      headers: {
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);

      if (decoded is Map && decoded['data'] is List) {
        return (decoded['data'] as List)
            .map((e) => FieldModel.fromJson(e))
            .toList();
      }

      if (decoded is List) {
        return decoded.map((e) => FieldModel.fromJson(e)).toList();
      }

      throw Exception('Unexpected response format when loading fields');
    } else {
      throw Exception('Failed to load fields');
    }
  }

  // ================= GET FIELD DETAIL =================
  Future<FieldModel> getFieldDetail(int id) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/fields/$id'),
      headers: {
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);

      if (decoded is Map && decoded.containsKey('data')) {
        return FieldModel.fromJson(decoded['data']);
      }

      return FieldModel.fromJson(decoded);
    } else {
      throw Exception('Failed to load field detail');
    }
  }

  // ================= CREATE FIELD =================
  Future<FieldModel> createField(FieldModel field) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/fields'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'userId': field.userId,
        'name': field.name,
        'area': field.area,
        'note': field.note,
      }),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      final decoded = jsonDecode(response.body);

      if (decoded is Map && decoded.containsKey('data')) {
        return FieldModel.fromJson(decoded['data']);
      }

      return FieldModel.fromJson(decoded);
    } else {
      throw Exception('Failed to create field');
    }
  }

  // ================= UPDATE FIELD =================
  Future<void> updateField({
    required int id,
    required int userId,
    required String name,
    double? area,
    String? note,
  }) async {
    final response = await _client.put(
      Uri.parse('${ApiConfig.baseUrl}/fields/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'userId': userId,
        'name': name,
        'area': area,
        'note': note,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update field');
    }
  }

  // ================= DELETE FIELD =================
  Future<void> deleteField(int id, int userId) async {
    final response = await _client.delete(
      Uri.parse('${ApiConfig.baseUrl}/fields/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'userId': userId}),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to delete field');
    }
  }
}