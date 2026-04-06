import 'package:flutter/material.dart';
import 'package:ai_rice_leaf/models/field_model.dart';
import 'package:ai_rice_leaf/services/field_service.dart';

class FieldProvider extends ChangeNotifier {
  final FieldService _service = FieldService();

  List<FieldModel> _fields = [];
  bool _loading = false;

  List<FieldModel> get fields => _fields;
  bool get isLoading => _loading;

  Future<void> loadFields(int userId) async {
    try {
      _loading = true;
      notifyListeners();

      _fields = await _service.fetchFields(userId);
    } catch (e) {
      debugPrint("Load fields error: $e");
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> addField(FieldModel field) async {
    try {
      final created = await _service.createField(field);
      _fields.insert(0, created);
      notifyListeners();
    } catch (e) {
      debugPrint("Add field error: $e");
    }
  }

  Future<void> updateField(FieldModel field) async {
    try {
      await _service.updateField(
        id: field.id,
        userId: field.userId,
        name: field.name,
        area: field.area,
        note: field.note,
      );

      final index = _fields.indexWhere((f) => f.id == field.id);

      if (index != -1) {
        _fields[index] = field;
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Update field error: $e");
    }
  }

  Future<void> deleteField(int id, int userId) async {
    try {
      await _service.deleteField(id, userId);
      _fields.removeWhere((f) => f.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint("Delete field error: $e");
    }
  }
}