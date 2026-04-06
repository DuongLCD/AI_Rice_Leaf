import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

class NewsService {
  final String rssUrl =
      "https://vnexpress.net/rss/nong-nghiep.rss";

  final List<String> allowedKeywords = [
    "lúa",
    "bệnh hại trên cây lúa",
  ];

  Future<List<Map<String, dynamic>>> fetchRiceNews({
    String? keyword,
  }) async {
    final response = await http.get(Uri.parse(rssUrl));

    if (response.statusCode != 200) {
      throw Exception("Cannot fetch RSS");
    }

    final document = XmlDocument.parse(response.body);
    final items = document.findAllElements('item');

    List<Map<String, dynamic>> results = [];

    for (var item in items) {
      final title = item.getElement('title')?.innerText ?? "";
      final link = item.getElement('link')?.innerText ?? "";
      final pubDate =
          item.getElement('pubDate')?.innerText ?? "";

      final lowerTitle = title.toLowerCase();

      bool match = false;

      // Nếu có keyword từ query
      if (keyword != null && keyword.isNotEmpty) {
        match = lowerTitle.contains(keyword.toLowerCase());
      } else {
        // Nếu không truyền keyword → lọc theo 2 keyword mặc định
        match = allowedKeywords.any(
          (k) => lowerTitle.contains(k),
        );
      }

      if (match) {
        results.add({
          "title": title,
          "link": link,
          "pubDate": pubDate,
          "source": "VNExpress",
        });
      }
    }

    return results.take(20).toList();
  }
}