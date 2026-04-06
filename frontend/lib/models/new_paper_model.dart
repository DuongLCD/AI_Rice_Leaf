class NewsModel {
  final String title;
  final String link;
  final String pubDate;
  final String source;

  NewsModel({
    required this.title,
    required this.link,
    required this.pubDate,
    required this.source,
  });

  factory NewsModel.fromJson(Map<String, dynamic> json) {
    return NewsModel(
      title: json['title'] ?? '',
      link: json['link'] ?? '',
      pubDate: json['pubDate'] ?? '',
      source: json['source'] ?? '',
    );
  }
}