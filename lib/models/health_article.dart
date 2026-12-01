import '../services/api_service.dart';

/// The fields returned by the Laravel `articles` table through `/api/articles`.
class HealthArticle {
  const HealthArticle({
    required this.id,
    required this.title,
    required this.content,
    required this.imageUrl,
    required this.category,
    required this.author,
    required this.publishedAt,
  });

  final int? id;
  final String title;
  final String content;
  final String imageUrl;
  final String category;
  final String author;
  final String publishedAt;

  static String _value(dynamic value, [String fallback = '']) {
    if (value is Map) {
      return _value(value['name'] ?? value['title'], fallback);
    }
    final result = value?.toString().trim() ?? '';
    return result.isEmpty ? fallback : result;
  }

  static String _dateLabel(dynamic value) {
    final raw = _value(value);
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    final day = parsed.day.toString().padLeft(2, '0');
    final month = parsed.month.toString().padLeft(2, '0');
    return '$day/$month/${parsed.year}';
  }

  factory HealthArticle.fromJson(Map<String, dynamic> data) {
    final rawId = data['id'];
    return HealthArticle(
      id: rawId is int ? rawId : int.tryParse(_value(rawId)),
      title: _value(data['title'] ?? data['name'], 'Artikel tanpa judul'),
      content: _value(data['content'] ?? data['excerpt'] ?? data['summary']),
      imageUrl: ApiService.articleImageUrl(
        _value(data['image_url']),
        imagePath: _value(data['image']),
      ),
      category: _value(data['category'] ?? data['type'], 'Kesehatan'),
      author: _value(data['author'], 'Tim Helavio'),
      publishedAt: _dateLabel(data['published_at'] ?? data['created_at']),
    );
  }
}
