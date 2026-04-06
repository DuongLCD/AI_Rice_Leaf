import '../models/disease_record_model.dart';
import '../repositories/disease_record_repository.dart';
import '../services/ai_service.dart';

class DiseaseService {
  final DiseaseRecordRepository repository;

  DiseaseService(this.repository);

  Future<DiseaseRecord> processScan({
  required int fieldId,
  required String imageUrl,
  required String diseaseName,
  required double confidence,
  String? advice,
}) async {
  String finalAdvice;
  if (advice != null && advice.isNotEmpty) {
    finalAdvice = advice;
  } else {
    final confidencePercent = (confidence * 100).toStringAsFixed(1);
    final prompt = """
          Bạn là chuyên gia bệnh hại lúa tại Việt Nam.

          AI phát hiện:
          Bệnh: $diseaseName
          Độ tin cậy: $confidencePercent %

          CHỈ trả về JSON sau, KHÔNG có text nào khác, KHÔNG markdown:
          {"description":"...","cause":"...","treatment":"...","prevention":"..."}

          Mỗi trường tối đa 60 từ. Viết tiếng Việt dễ hiểu cho nông dân.
          Không nêu tên thuốc hóa học.
          """;
    try {
      final raw = await AiService.generateAdvice(prompt);
      final clean = raw
          .replaceAll(RegExp(r'```json', caseSensitive: false), '')
          .replaceAll(RegExp(r'```'), '')
          .trim();
      final start = clean.indexOf('{');
      final end   = clean.lastIndexOf('}');
      finalAdvice = (start != -1 && end != -1)
          ? clean.substring(start, end + 1)
          : raw;
    } catch (e) {
      finalAdvice = "Không thể tạo lời khuyên lúc này.";
    }
  }

  return repository.create(DiseaseRecord(
    id:          0,
    fieldId:     fieldId,
    imageUrl:    imageUrl,
    diseaseName: diseaseName,
    confidence:  confidence,
    advice:      finalAdvice,
    status:      "active",
    createdAt:   DateTime.now(),
  ));
}

  Future<void> updateStatus(int id, String status) {
    return repository.updateStatus(id, status);
  }
}