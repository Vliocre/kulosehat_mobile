import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/health_article.dart';

class ArticleDetailScreen extends StatelessWidget {
  ArticleDetailScreen({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.category,
    required this.readTime,
    this.content = '',
    this.author = 'Tim Helavio',
    this.publishedAt = '',
  });

  final String title;
  final String imageUrl;
  final String category;
  final String readTime;
  final String content;
  final String author;
  final String publishedAt;
  final ApiService _api = ApiService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FBFF),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFFF7FBFF),
        foregroundColor: const Color(0xFF0D5C9E),
        title: const Text('Detail Artikel'),
        actions: [IconButton(icon: const Icon(Icons.share), onPressed: () {})],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [_headerImage(), _contentCard(context)],
        ),
      ),
    );
  }

  Widget _headerImage() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: imageUrl.isEmpty
          ? Container(
              height: 260,
              color: const Color(0xFFE7F4F1),
              child: const Icon(
                Icons.article_outlined,
                size: 56,
                color: Color(0xFF0F796B),
              ),
            )
          : imageUrl.startsWith('assets/')
          ? Image.asset(imageUrl, height: 260, fit: BoxFit.cover)
          : Image.network(
              imageUrl,
              height: 260,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 260,
                color: const Color(0xFFE8F4ED),
                child: const Icon(
                  Icons.broken_image,
                  size: 56,
                  color: Color(0xFF8AAA89),
                ),
              ),
            ),
    );
  }

  Widget _contentCard(BuildContext context) {
    return Container(
      transform: Matrix4.translationValues(0, -24, 0),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
      decoration: const BoxDecoration(
        color: Color(0xFFFFFFFF),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D5C9E).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  category,
                  style: const TextStyle(
                    color: Color(0xFF0D5C9E),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                readTime,
                style: const TextStyle(color: Color(0xFF677C86), fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF0F2D4A),
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const CircleAvatar(
                radius: 16,
                backgroundImage: NetworkImage(
                  'https://images.unsplash.com/photo-1500648767791-00dcc994a43e',
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    author,
                    style: const TextStyle(
                      color: Color(0xFF0F2D4A),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    publishedAt.isNotEmpty
                        ? publishedAt
                        : 'Tanggal tidak tersedia',
                    style: const TextStyle(
                      color: Color(0xFF9DB7AF),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            content,
            style: const TextStyle(
              color: Color(0xFF4F636F),
              fontSize: 15,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 28),
          _buildRecommendedArticles(context),
        ],
      ),
    );
  }

  Widget _buildRecommendedArticles(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: _api.getArticles(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 118,
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFF0D5C9E)),
            ),
          );
        }

        final articles = (snapshot.data ?? [])
            .whereType<Map>()
            .map(
              (item) => HealthArticle.fromJson(Map<String, dynamic>.from(item)),
            )
            .where((article) => article.title != title)
            .take(5)
            .toList();

        if (articles.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Rekomendasi Artikel',
              style: TextStyle(
                color: Color(0xFF0D5C9E),
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 132,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: articles.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  return _recommendedCard(context, articles[index]);
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _recommendedCard(BuildContext context, HealthArticle article) {
    final recommendedTitle = article.title;
    final recommendedCategory = article.category;
    final recommendedImage = article.imageUrl;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ArticleDetailScreen(
              title: recommendedTitle,
              imageUrl: recommendedImage,
              category: recommendedCategory,
              readTime: article.publishedAt,
              content: article.content,
              author: article.author,
              publishedAt: article.publishedAt,
            ),
          ),
        );
      },
      child: Container(
        width: 260,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF7FBFF),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE4EEF5)),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: recommendedImage.isNotEmpty
                  ? Image.network(
                      recommendedImage,
                      width: 82,
                      height: 108,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _recommendationFallback(),
                    )
                  : _recommendationFallback(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    recommendedCategory,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF0D5C9E),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    recommendedTitle,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF0F2D4A),
                      fontSize: 14,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recommendationFallback() {
    return Container(
      width: 82,
      height: 108,
      color: const Color(0xFFE8F4ED),
      child: const Icon(
        Icons.article_outlined,
        color: Color(0xFF0D5C9E),
        size: 30,
      ),
    );
  }
}
