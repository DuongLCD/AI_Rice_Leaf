import 'dart:io';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pytorch_lite/pytorch_lite.dart';
import '../config/api_config.dart';
import 'dart:math' as math;

class AIService {
  ClassificationModel? _model;
  bool _isLoaded = false;

  Future<void> loadModel() async {
    if (_isLoaded) return;

    try {
      _model = await PytorchLite.loadClassificationModel(
        'assets/cnn/rice_resnet50_mobile_v4.ptl',
        224,
        224,
        8,
        labelPath: 'assets/cnn/labels.txt',
      );

      _isLoaded = true;
      print("Model loaded successfully");
    } catch (e) {
      _isLoaded = false;
      print("Load model error: $e");
      rethrow;
    }
  }

  // ================= PREDICT LOCAL MODEL =================

  Future<Map<String, dynamic>> predict(File imageFile) async {
  await loadModel();

  final rawScores = await _model!.getImagePredictionList(
    await imageFile.readAsBytes(),
    mean: [0.485, 0.456, 0.406],
    std: [0.229, 0.224, 0.225],
  );

  if (rawScores.isEmpty) {
    return {"diseaseName": "Unknown", "confidence": 0.0, "scores": []};
  }

  
  final maxLogit = rawScores.reduce((a, b) => a > b ? a : b);
  final expVals = rawScores.map((x) => math.exp(x - maxLogit)).toList();
  final expSum = expVals.reduce((a, b) => a + b);
  final scores = expVals.map((x) => x / expSum).toList();

  int maxIndex = 0;
  double maxScore = scores[0];
  for (int i = 1; i < scores.length; i++) {
    if (scores[i] > maxScore) {
      maxScore = scores[i];
      maxIndex = i;
    }
  }

  final labels = _model!.labels;

  return {
    "diseaseName": labels[maxIndex],
    "confidence": maxScore,
    "scores": scores.asMap().entries
        .map((e) => {"label": labels[e.key], "score": e.value})
        .toList(),
  };
}

  // ================= CALL BACKEND AI ADVICE =================

  Future<String> getAdvice({
  required String diseaseName,
  required double confidence,
}) async {

  final response = await http.post(
    Uri.parse("${ApiConfig.baseUrl}/diseases/advice"),
    headers: {
      "Content-Type": "application/json"
    },
    body: jsonEncode({
      "diseaseName": diseaseName,
      "confidence": confidence
    }),
  );

  if (response.statusCode != 200) {
    throw Exception("Failed to get AI advice");
  }

  final data = jsonDecode(response.body);

  return data["advice"] ?? "Không có khuyến nghị.";
}
}