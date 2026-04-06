import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/new_paper_model.dart';
import '../config/api_config.dart';

class NewsService {

  Future<List<NewsModel>> fetchNews() async {

    final url = Uri.parse("${ApiConfig.baseUrl}/news/");

    final response = await http.get(url);

    if (response.statusCode != 200) {
      throw Exception("Failed to load news");
    }

    final data = jsonDecode(response.body);

    List newsList = data["data"];

    return newsList
        .map((e) => NewsModel.fromJson(e))
        .toList();
  }
}