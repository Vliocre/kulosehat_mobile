import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/health_article.dart';
import '../services/api_service.dart';
import '../theme/helavio_theme.dart';
import '../widgets/helavio_shared_transition.dart';
import 'alice_ai_screen.dart';

class ArticleDetailScreen extends StatefulWidget {
  const ArticleDetailScreen({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.category,
    required this.readTime,
    this.content = '',
    this.author = 'Tim Helavio',
    this.publishedAt = '',
    this.articleId,
    this.heroTag,
  });

  final String title;
  final String imageUrl;
  final String category;
  final String readTime;
  final String content;
  final String author;
  final String publishedAt;
  final int? articleId;
  final String? heroTag;

  @override
  State<ArticleDetailScreen> createState() => _ArticleDetailScreenState();
}

enum _ArticleBlockType { heading, paragraph, bullet }

class _ArticleBlock {
  const _ArticleBlock(this.type, this.text);

  final _ArticleBlockType type;
  final String text;
}

class _ArticleDetailScreenState extends State<ArticleDetailScreen> {
  final ApiService _api = ApiService();
  late Future<List<HealthArticle>> _recommendedFuture;
  bool _isSaved = false;
  String _savedKey = 'helavio.article.saved.guest';

  String get _articleStorageId =>
      widget.articleId?.toString() ?? '${widget.title}|${widget.publishedAt}';

  @override
  void initState() {
    super.initState();
    _recommendedFuture = _loadRecommended();
    _loadBookmarkState();
  }

  Future<void> _loadBookmarkState() async {
    try {
      final user = await _api.getSavedUser();
      final key =
          'helavio.article.saved.${user?['id'] ?? user?['email'] ?? 'guest'}';
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(key) ?? const [];
      if (!mounted) return;
      setState(() {
        _savedKey = key;
        _isSaved = list.contains(_articleStorageId);
      });
    } catch (_) {}
  }

  Future<void> _toggleBookmark() async {
    final next = !_isSaved;
    setState(() => _isSaved = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = List<String>.from(prefs.getStringList(_savedKey) ?? const []);
      if (next) {
        if (!list.contains(_articleStorageId)) list.add(_articleStorageId);
      } else {
        list.remove(_articleStorageId);
      }
      await prefs.setStringList(_savedKey, list);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            next
                ? 'Artikel disimpan ke daftar bacaan Anda.'
                : 'Artikel dihapus dari daftar tersimpan.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (_) {
      if (mounted) setState(() => _isSaved = !next);
    }
  }

  Future<void> _copyShareSummary() async {
    final plain = _plainText(widget.content);
    final excerpt = plain.length > 160 ? '${plain.substring(0, 160)}...' : plain;
    await Clipboard.setData(
      ClipboardData(text: '${widget.title}\n\n$excerpt\n\nHelavio Kesehatan'),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Ringkasan artikel disalin ke clipboard.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<List<HealthArticle>> _loadRecommended() async {
    try {
      final rows = await _api.getArticles();
      return rows
          .whereType<Map>()
          .map((item) => HealthArticle.fromJson(Map<String, dynamic>.from(item)))
          .where((article) => article.title != widget.title)
          .take(5)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static String _decodeEntities(String input) {
    return input
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#039;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&middot;', '·')
        .replaceAll('&bull;', '•')
        .replaceAll(RegExp(r'[ \t]+'), ' ');
  }

  static String _plainText(String html) {
    final stripped = html
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
    return _decodeEntities(stripped).trim();
  }

  static List<_ArticleBlock> _parseArticleBlocks(String raw) {
    if (raw.trim().isEmpty) return const [];

    final normalized = raw
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</(p|div|section|article)>', caseSensitive: false), '\n\n')
        .replaceAll(
          RegExp(r'<h[1-6][^>]*>', caseSensitive: false),
          '\n\n[[H]]',
        )
        .replaceAll(RegExp(r'</h[1-6]>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '\n[[B]]')
        .replaceAll(RegExp(r'</li>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]*>'), '');

    final decoded = _decodeEntities(normalized);
    final chunks = decoded
        .split(RegExp(r'\n{2,}'))
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty);

    final blocks = <_ArticleBlock>[];
    for (final chunk in chunks) {
      for (final line in chunk.split('\n')) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) continue;
        if (trimmed.startsWith('[[H]]')) {
          final text = trimmed.replaceFirst('[[H]]', '').trim();
          if (text.isNotEmpty) {
            blocks.add(_ArticleBlock(_ArticleBlockType.heading, text));
          }
        } else if (trimmed.startsWith('[[B]]')) {
          final text = trimmed.replaceFirst('[[B]]', '').trim();
          if (text.isNotEmpty) {
            blocks.add(_ArticleBlock(_ArticleBlockType.bullet, text));
          }
        } else {
          blocks.add(_ArticleBlock(_ArticleBlockType.paragraph, trimmed));
        }
      }
    }
    return blocks;
  }

  String _computedReadTime() {
    final words = _plainText(widget.content)
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .length;
    if (words > 0) {
      final mins = (words / 180).ceil().clamp(1, 30);
      return '$mins menit baca';
    }
    if (widget.readTime.toLowerCase().contains('menit')) {
      return widget.readTime;
    }
    return '2 menit baca';
  }

  String _formattedDate() {
    final raw = widget.publishedAt.trim();
    if (raw.isEmpty) return 'Terbaru';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final slashParts = raw.split('/');
    if (slashParts.length == 3) {
      final d = int.tryParse(slashParts[0]);
      final m = int.tryParse(slashParts[1]);
      final y = int.tryParse(slashParts[2]);
      if (d != null && m != null && y != null && m >= 1 && m <= 12) {
        return '$d ${months[m - 1]} $y';
      }
    }
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt != null) {
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    }
    return raw;
  }

  String _authorInitials(String name) {
    final cleaned = name
        .replaceFirst(RegExp(r'^(dr\.|drg\.|prof\.)\s*', caseSensitive: false), '')
        .trim();
    final parts = cleaned.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'TH';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final blocks = _parseArticleBlocks(widget.content);
    final readTimeLabel = _computedReadTime();
    final dateLabel = _formattedDate();
    final authorName =
        widget.author.trim().isEmpty ? 'Tim Medis Helavio' : widget.author.trim();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: HelavioColors.canvas,
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 268,
              pinned: true,
              elevation: 0,
              backgroundColor: HelavioColors.tealDark,
              foregroundColor: Colors.white,
              title: const Text(
                'Detail Artikel',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              leading: Padding(
                padding: const EdgeInsets.all(8),
                child: _CircleHeaderAction(
                  icon: Icons.arrow_back_ios_new_rounded,
                  tooltip: 'Kembali',
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: _CircleHeaderAction(
                    icon: _isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    tooltip: _isSaved ? 'Hapus dari simpanan' : 'Simpan artikel',
                    onTap: _toggleBookmark,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 8, 12, 8),
                  child: _CircleHeaderAction(
                    icon: Icons.share_outlined,
                    tooltip: 'Salin ringkasan artikel',
                    onTap: _copyShareSummary,
                  ),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.parallax,
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    HelavioHero(
                      tag: widget.heroTag,
                      child: _buildCoverImage(),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x66062E28),
                            Color(0x14062E28),
                            Color(0x78062E28),
                          ],
                          stops: [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                    const Positioned(
                      left: 0,
                      right: 0,
                      bottom: -1,
                      height: 24,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(28),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(22, 6, 22, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Meta row: category pill + read time + date
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: HelavioColors.softTint,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            widget.category.isEmpty
                                ? 'Kesehatan'
                                : widget.category,
                            style: const TextStyle(
                              color: HelavioColors.tealDark,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 14,
                              color: HelavioColors.muted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$readTimeLabel · $dateLabel',
                              style: const TextStyle(
                                color: HelavioColors.muted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Headline
                    Text(
                      widget.title,
                      style: const TextStyle(
                        color: HelavioColors.ink,
                        fontSize: 23,
                        height: 1.28,
                        letterSpacing: -0.35,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Author bar (clean initials avatar, no fake remote photo)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: HelavioColors.canvas,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 19,
                            backgroundColor: HelavioColors.tealDark,
                            child: Text(
                              _authorInitials(authorName),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  authorName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: HelavioColors.ink,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Ditinjau tim editorial kesehatan Helavio',
                                  style: TextStyle(
                                    color: HelavioColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.verified_rounded,
                            size: 18,
                            color: HelavioColors.tealDark,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Structured Editorial Body
                    if (blocks.isEmpty)
                      Text(
                        widget.content.trim().isEmpty
                            ? 'Konten artikel belum tersedia.'
                            : _plainText(widget.content),
                        style: const TextStyle(
                          color: Color(0xFF2B433E),
                          fontSize: 15.5,
                          height: 1.72,
                        ),
                      )
                    else
                      ...blocks.map(_buildBlockWidget),

                    const SizedBox(height: 24),

                    // Ask Alice AI CTA Strip
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: HelavioColors.softTint,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: HelavioColors.tealDark,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(
                              Icons.auto_awesome_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Masih ada pertanyaan?',
                                  style: TextStyle(
                                    color: HelavioColors.ink,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Tanyakan topik artikel ini langsung ke Asisten AI.',
                                  style: TextStyle(
                                    color: HelavioColors.muted,
                                    fontSize: 12.5,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const AliceAiScreen(),
                                ),
                              );
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: HelavioColors.tealDark,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              minimumSize: Size.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Tanya',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),
                    const Text(
                      'Informasi ini bersifat edukatif dan tidak menggantikan pemeriksaan dokter secara langsung.',
                      style: TextStyle(
                        color: HelavioColors.muted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Recommended Articles Section
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 34),
                child: _buildRecommendedArticles(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlockWidget(_ArticleBlock block) {
    switch (block.type) {
      case _ArticleBlockType.heading:
        return Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 8),
          child: Text(
            block.text,
            style: const TextStyle(
              color: HelavioColors.ink,
              fontSize: 17.5,
              height: 1.32,
              fontWeight: FontWeight.w800,
            ),
          ),
        );
      case _ArticleBlockType.bullet:
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, right: 10),
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: HelavioColors.tealDark,
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(
                child: Text(
                  block.text,
                  style: const TextStyle(
                    color: Color(0xFF2B433E),
                    fontSize: 15.5,
                    height: 1.68,
                  ),
                ),
              ),
            ],
          ),
        );
      case _ArticleBlockType.paragraph:
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text(
            block.text,
            style: const TextStyle(
              color: Color(0xFF2B433E),
              fontSize: 15.5,
              height: 1.72,
            ),
          ),
        );
    }
  }

  Widget _buildCoverImage() {
    if (widget.imageUrl.isEmpty) {
      return Container(
        decoration: const BoxDecoration(gradient: HelavioColors.headerGradient),
        child: const Center(
          child: Icon(
            Icons.article_outlined,
            size: 56,
            color: Color(0x88FFFFFF),
          ),
        ),
      );
    }
    if (widget.imageUrl.startsWith('assets/')) {
      return Image.asset(widget.imageUrl, fit: BoxFit.cover);
    }
    return Image.network(
      widget.imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        decoration: const BoxDecoration(gradient: HelavioColors.headerGradient),
        child: const Center(
          child: Icon(
            Icons.article_outlined,
            size: 52,
            color: Color(0x88FFFFFF),
          ),
        ),
      ),
    );
  }

  Widget _buildRecommendedArticles(BuildContext context) {
    return FutureBuilder<List<HealthArticle>>(
      future: _recommendedFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 120,
            child: Center(
              child: CircularProgressIndicator(color: HelavioColors.tealDark),
            ),
          );
        }

        final articles = snapshot.data ?? const [];
        if (articles.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Bacaan Terkait Lainnya',
              style: TextStyle(
                color: HelavioColors.ink,
                fontWeight: FontWeight.w800,
                fontSize: 17.5,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 126,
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
    final recTag =
        'rec-article-${widget.articleId ?? 0}-${article.id ?? article.title}';
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute<void>(
            builder: (_) => ArticleDetailScreen(
              articleId: article.id,
              title: article.title,
              imageUrl: article.imageUrl,
              category: article.category,
              readTime: '',
              content: article.content,
              author: article.author,
              publishedAt: article.publishedAt,
              heroTag: recTag,
            ),
          ),
        );
      },
      child: Container(
        width: 274,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: HelavioColors.cardShadow,
        ),
        child: Row(
          children: [
            HelavioHero(
              tag: recTag,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: article.imageUrl.isNotEmpty
                    ? Image.network(
                        article.imageUrl,
                        width: 84,
                        height: 102,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _recommendationFallback(),
                      )
                    : _recommendationFallback(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    article.category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: HelavioColors.tealDark,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    article.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: HelavioColors.ink,
                      fontSize: 13.5,
                      height: 1.3,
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
      width: 84,
      height: 102,
      color: HelavioColors.softTint,
      child: const Icon(
        Icons.article_outlined,
        color: HelavioColors.tealDark,
        size: 28,
      ),
    );
  }
}

class _CircleHeaderAction extends StatelessWidget {
  const _CircleHeaderAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.28),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 18, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
