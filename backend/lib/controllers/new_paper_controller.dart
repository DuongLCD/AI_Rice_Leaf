import 'dart:convert';
import 'package:shelf/shelf.dart';
import '../services/new_paper_service.dart';

class NewsController {
  final NewsService _newsService;

  NewsController(this._newsService);

  Future<Response> getNews(Request request) async {
    final keyword =
        request.url.queryParameters['keyword'];

    final news = await _newsService.fetchRiceNews(
      keyword: keyword,
    );

    return Response.ok(
      jsonEncode({
        "success": true,
        "count": news.length,
        "data": news,
      }),
      headers: {"Content-Type": "application/json"},
    );
  }
}