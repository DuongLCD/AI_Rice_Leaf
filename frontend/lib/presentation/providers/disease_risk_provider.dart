import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/disease_service.dart';
import '../../services/location_service.dart';

class DiseaseRiskProvider with ChangeNotifier {
  final DiseaseService _diseaseService = DiseaseService();

  Map<String, dynamic>? _riskData;
  bool _isLoading = false;
  String? _error;

  Map<String, dynamic>? get riskData => _riskData;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadRisk() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) {
        _error = 'Chưa đăng nhập';
        return;
      }
      final position = await LocationService.getCurrentPosition();
      final data = await _diseaseService.predictWeatherRisk(
        lat: position.latitude,
        lon: position.longitude,
        token: token,
      );
      _riskData = data;
    } catch (e) {
      _error = e.toString();
      debugPrint('Disease risk error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _riskData = null;
    _error = null;
    notifyListeners();
  }
}