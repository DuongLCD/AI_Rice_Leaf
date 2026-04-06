import 'package:groq/groq.dart';
import 'package:dotenv/dotenv.dart';

class AiService {
  static late final Groq groq;

  static Future<void> init() async {
    final env = DotEnv()..load();
    final apiKey = env['GROQ_API_KEY'];

    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('Thiếu GROQ_API_KEY trong .env');
    }

    final configuration = Configuration(
      model: "llama-3.3-70b-versatile", // Model mạnh, hỗ trợ tiếng Việt tốt
      temperature: 0.7,
      seed: 42, // Để kết quả lặp lại giống nhau khi test (tùy chọn)
    );

    groq = Groq(
      apiKey: apiKey,
      configuration: configuration,
    );

    // Chỉ gọi hàm, KHÔNG gán giá trị
    groq.startChat();  // ← sửa ở đây
    print('Groq chat session initialized successfully');
  }

  /// Gửi prompt và lấy lời khuyên từ Groq
  static Future<String> generateAdvice(String prompt) async {
    try {
      final response = await groq.sendMessage(prompt);
      final reply = response.choices.first.message.content;

      if (reply.isNotEmpty) {
        print('Groq advice success (length: ${reply.length})');
        return reply.trim();
      } else {
        print('Groq trả về nội dung rỗng');
        return 'Hiện chưa có lời khuyên cụ thể từ AI. Vui lòng theo dõi thời tiết và ruộng thường xuyên.';
      }
    } catch (e) {
      print('Groq error: $e');
      return 'Chức năng tạo lời khuyên đang gặp sự cố. Vui lòng thử lại sau.';
    }
  }
}