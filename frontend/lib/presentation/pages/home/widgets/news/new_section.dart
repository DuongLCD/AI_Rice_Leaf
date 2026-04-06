import 'package:flutter/material.dart';
import 'package:ai_rice_leaf/models/new_paper_model.dart';
import 'new_card.dart';

class NewsSection extends StatelessWidget {
  final bool loading;
  final List<NewsModel> newsList;

  const NewsSection({
    super.key,
    required this.loading,
    required this.newsList,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tin tức lúa',
          style: TextStyle(color: Color.fromARGB(255, 118, 231, 98), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (loading)
          const Center(child: CircularProgressIndicator(color: Colors.white))
        else if (newsList.isEmpty)
          const Text("Chưa có tin tức", style: TextStyle(color: Colors.white54))
        else
          SizedBox(
            height: 140,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: newsList.length,
              itemBuilder: (context, index) {
                final news = newsList[index];
                return Padding(
                  padding: EdgeInsets.only(right: index == newsList.length - 1 ? 0 : 12),
                  child: SizedBox(width: 280, child: NewsCard(news: news)),
                );
              },
            ),
          ),
      ],
    );
  }
}