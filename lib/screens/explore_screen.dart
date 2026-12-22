import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/health_article.dart';
import '../services/api_service.dart';
import '../theme/helavio_theme.dart';
import '../widgets/helavio_shared_transition.dart';
import 'article_detail_screen.dart';

class ExploreScreen extends StatefulWidget {
  final String initialQuery;
  final Future<List<dynamic>> Function()? loadArticles;
  final VoidCallback? onBack;

  const ExploreScreen({
    super.key,
    this.initialQuery = '',
    this.loadArticles,
    this.onBack,
  });

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

enum _ArticleOrder { newest, oldest, title }

class _ExploreScreenState extends State<ExploreScreen> {
  final _api = ApiService();
  final _search = TextEditingController();
  List<HealthArticle> _articles = [];
  final Set<String> _saved = {};
  String _savedKey = 'helavio.article.saved.guest';
  bool _loading = true;
  bool _error = false;
  bool _savedOnly = false;
  bool _saving = false;
  String _category = 'Semua Artikel';
  _ArticleOrder _order = _ArticleOrder.newest;

  static const _categories = [
    'Semua Artikel',
    'Bayi',
    'Remaja',
    'Dewasa',
    'Lansia',
  ];

  @override
  void initState() {
    super.initState();
    _search.text = widget.initialQuery;
    _loadSaved();
    _loadData();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadSaved() async {
    try {
      final user = await _api.getSavedUser();
      final key =
          'helavio.article.saved.${user?['id'] ?? user?['email'] ?? 'guest'}';
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _savedKey = key;
        _saved.addAll(prefs.getStringList(key) ?? const []);
      });
    } catch (_) {}
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final rows = await (widget.loadArticles?.call() ?? _api.getArticles())
          .timeout(const Duration(seconds: 12));
      final articles = rows
          .whereType<Map>()
          .map((row) => HealthArticle.fromJson(Map<String, dynamic>.from(row)))
          .toList();
      if (mounted) setState(() => _articles = articles);
    } catch (_) {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _key(HealthArticle article) =>
      article.id?.toString() ?? '${article.title}|${article.publishedAt}';

  DateTime? _date(String value) {
    final parts = value.split('/');
    if (parts.length == 3) {
      final d = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final y = int.tryParse(parts[2]);
      if (d != null && m != null && y != null) return DateTime(y, m, d);
    }
    return DateTime.tryParse(value);
  }

  String _excerpt(String html) {
    return html
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _readMinutes(HealthArticle article) {
    final words = _excerpt(article.content)
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .length;
    final mins = words > 0 ? (words / 180).ceil().clamp(1, 30) : 2;
    return '$mins menit baca';
  }

  List<HealthArticle> get _visible {
    final query = _search.text.trim().toLowerCase();
    final result = _articles
        .where(
          (article) =>
              (_category == 'Semua Artikel' ||
                  article.category.toLowerCase() == _category.toLowerCase()) &&
              (!_savedOnly || _saved.contains(_key(article))) &&
              (query.isEmpty ||
                  '${article.title} ${article.content} ${article.category}'
                      .toLowerCase()
                      .contains(query)),
        )
        .toList();
    result.sort((a, b) {
      if (_order == _ArticleOrder.title) {
        return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
      final ad = _date(a.publishedAt);
      final bd = _date(b.publishedAt);
      final comparison = ad != null && bd != null ? bd.compareTo(ad) : 0;
      final stable = comparison == 0
          ? _articles.indexOf(a).compareTo(_articles.indexOf(b))
          : comparison;
      return _order == _ArticleOrder.oldest ? -stable : stable;
    });
    return result;
  }

  Future<void> _toggleSaved(HealthArticle article) async {
    if (_saving) return;
    _saving = true;
    final key = _key(article);
    final before = _saved.contains(key);
    setState(() {
      before ? _saved.remove(key) : _saved.add(key);
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setStringList(_savedKey, _saved.toList())) {
        throw StateError('save failed');
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          before ? _saved.add(key) : _saved.remove(key);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Artikel belum berhasil disimpan. Coba lagi.'),
          ),
        );
      }
    } finally {
      _saving = false;
    }
  }

  String _heroTagFor(HealthArticle article) {
    final idKey = article.id?.toString() ?? article.title;
    return 'explore-article-$idKey';
  }

  Future<void> _openArticle(HealthArticle article) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ArticleDetailScreen(
          articleId: article.id,
          title: article.title,
          imageUrl: article.imageUrl,
          category: article.category,
          readTime: _readMinutes(article),
          content: article.content,
          author: article.author,
          publishedAt: article.publishedAt,
          heroTag: _heroTagFor(article),
        ),
      ),
    );
    if (mounted) _loadSaved();
  }

  Future<void> _sort() async {
    final chosen = await showModalBottomSheet<_ArticleOrder>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Urutkan artikel',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: HelavioColors.ink,
                ),
              ),
            ),
            for (final option in _ArticleOrder.values)
              ListTile(
                title: Text(
                  const ['Terbaru', 'Terlama', 'Judul A-Z'][option.index],
                  style: const TextStyle(color: HelavioColors.ink),
                ),
                trailing: option == _order
                    ? const Icon(
                        Icons.check_rounded,
                        color: HelavioColors.tealDark,
                      )
                    : null,
                onTap: () => Navigator.pop(context, option),
              ),
          ],
        ),
      ),
    );
    if (chosen != null && mounted) setState(() => _order = chosen);
  }

  Future<void> _settings() async {
    final choice = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Pengaturan Artikel',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: HelavioColors.ink,
                ),
              ),
              subtitle: Text(
                'Artikel tersimpan disimpan di perangkat ini.',
                style: TextStyle(color: HelavioColors.muted),
              ),
            ),
            ListTile(
              title: const Text('Semua artikel'),
              trailing: !_savedOnly
                  ? const Icon(
                      Icons.check_rounded,
                      color: HelavioColors.tealDark,
                    )
                  : null,
              onTap: () => Navigator.pop(context, false),
            ),
            ListTile(
              title: const Text('Artikel tersimpan'),
              trailing: _savedOnly
                  ? const Icon(
                      Icons.check_rounded,
                      color: HelavioColors.tealDark,
                    )
                  : null,
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
    if (choice != null && mounted) setState(() => _savedOnly = choice);
  }

  Future<void> _more(HealthArticle article) async {
    final action = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                article.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: HelavioColors.ink,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(
                Icons.menu_book_outlined,
                color: HelavioColors.tealDark,
              ),
              title: const Text('Baca artikel'),
              onTap: () => Navigator.pop(context, 0),
            ),
            ListTile(
              leading: Icon(
                _saved.contains(_key(article))
                    ? Icons.bookmark_remove_outlined
                    : Icons.bookmark_add_outlined,
                color: HelavioColors.tealDark,
              ),
              title: Text(
                _saved.contains(_key(article))
                    ? 'Hapus dari tersimpan'
                    : 'Simpan artikel',
              ),
              onTap: () => Navigator.pop(context, 1),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 0) _openArticle(article);
    if (action == 1) _toggleSaved(article);
  }

  @override
  Widget build(BuildContext context) {
    final articles = _visible;
    final canPop = widget.onBack != null || Navigator.of(context).canPop();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: HelavioColors.canvas,
        body: Column(
          children: [
            // Clean Curved Helavio Teal Header
            Container(
              decoration: const BoxDecoration(
                gradient: HelavioColors.headerGradient,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(26),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (canPop) ...[
                            IconButton(
                              tooltip: 'Kembali',
                              onPressed:
                                  widget.onBack ??
                                  () => Navigator.maybePop(context),
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.14,
                                ),
                              ),
                              icon: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: Colors.white,
                                size: 17,
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Artikel Kesehatan',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: -0.25,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Bacaan medis pilihan dokter Helavio',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFFD5EFE9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Pengaturan artikel',
                            onPressed: _settings,
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white.withValues(
                                alpha: _savedOnly ? 0.28 : 0.14,
                              ),
                            ),
                            icon: Icon(
                              _savedOnly
                                  ? Icons.bookmark_rounded
                                  : Icons.tune_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Clean Borderless White Search Bar
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.search_rounded,
                              color: HelavioColors.tealDark,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                key: const ValueKey('article-search'),
                                controller: _search,
                                onChanged: (_) => setState(() {}),
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: HelavioColors.ink,
                                ),
                                decoration: const InputDecoration(
                                  filled: false,
                                  hintText: 'Cari topik, penyakit, atau nutrisi...',
                                  hintStyle: TextStyle(
                                    fontSize: 13.5,
                                    color: HelavioColors.muted,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ),
                            if (_search.text.isNotEmpty)
                              IconButton(
                                tooltip: 'Hapus pencarian',
                                onPressed: () {
                                  _search.clear();
                                  setState(() {});
                                },
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: HelavioColors.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Category Pills Row
            SizedBox(
              height: 54,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                itemCount: _categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final cat = _categories[index];
                  final active = _category == cat;
                  return InkWell(
                    key: ValueKey('article-category-$cat'),
                    onTap: () => setState(() => _category = cat),
                    borderRadius: BorderRadius.circular(999),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: active ? HelavioColors.tealDark : Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        cat,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: active ? Colors.white : HelavioColors.ink,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Main Scrollable Editorial Feed
            Expanded(
              child: RefreshIndicator(
                color: HelavioColors.tealDark,
                onRefresh: _loadData,
                child: _loading && _articles.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(
                            height: 260,
                            child: Center(
                              child: CircularProgressIndicator(
                                color: HelavioColors.tealDark,
                              ),
                            ),
                          ),
                        ],
                      )
                    : ListView(
                        key: const PageStorageKey('articles-feed'),
                        physics: const AlwaysScrollableScrollPhysics(),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 110),
                        children: [
                          // Section Title + Sort trigger
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _savedOnly
                                      ? 'Artikel Tersimpan'
                                      : 'Artikel Terbaru',
                                  style: const TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: HelavioColors.ink,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: _sort,
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.sort_rounded,
                                        size: 16,
                                        color: HelavioColors.tealDark,
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        'Urutkan',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: HelavioColors.tealDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          if (_loading)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 12),
                              child: LinearProgressIndicator(
                                color: HelavioColors.tealDark,
                                backgroundColor: HelavioColors.softTint,
                              ),
                            ),

                          if (_error)
                            _buildStateBox(
                              icon: Icons.wifi_off_rounded,
                              title: 'Artikel gagal dimuat',
                              subtitle:
                                  'Periksa koneksi internet Anda lalu coba muat ulang.',
                              actionLabel: 'Coba lagi',
                              onAction: _loadData,
                            )
                          else if (articles.isEmpty)
                            _buildStateBox(
                              icon: _savedOnly
                                  ? Icons.bookmark_border_rounded
                                  : Icons.article_outlined,
                              title: _savedOnly
                                  ? 'Belum ada artikel tersimpan yang cocok.'
                                  : _articles.isEmpty
                                  ? 'Belum ada artikel terbit.'
                                  : 'Artikel tidak ditemukan.',
                              subtitle: _savedOnly
                                  ? 'Ketuk ikon simpan pada artikel untuk membacanya kembali nanti.'
                                  : 'Coba gunakan kata kunci lain atau pilih kategori Semua Artikel.',
                              actionLabel: _savedOnly || _search.text.isNotEmpty
                                  ? 'Tampilkan Semua'
                                  : null,
                              onAction: () {
                                _search.clear();
                                setState(() {
                                  _savedOnly = false;
                                  _category = 'Semua Artikel';
                                });
                              },
                            )
                          else ...[
                            _buildFeaturedCard(articles.first),
                            if (articles.length > 1) ...[
                              const SizedBox(height: 14),
                              for (var i = 1; i < articles.length; i++) ...[
                                _buildArticleTile(articles[i]),
                                if (i != articles.length - 1)
                                  const SizedBox(height: 12),
                              ],
                            ],
                          ],
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturedCard(HealthArticle article) {
    final saved = _saved.contains(_key(article));
    final excerpt = _excerpt(article.content);
    final idKey = article.id?.toString() ?? article.title;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: HelavioColors.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: ValueKey('article-open-$idKey'),
            onTap: () => _openArticle(article),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Stack(
                  children: [
                    AspectRatio(
                      aspectRatio: 16 / 9,
                      child: HelavioHero(
                        tag: _heroTagFor(article),
                        child: _buildArticleImage(
                          article.imageUrl,
                          iconSize: 40,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          article.category,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: HelavioColors.tealDark,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 15, 16, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        article.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17.5,
                          height: 1.3,
                          fontWeight: FontWeight.w800,
                          color: HelavioColors.ink,
                        ),
                      ),
                      if (excerpt.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          excerpt,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            height: 1.5,
                            color: HelavioColors.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 6, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_readMinutes(article)}${article.publishedAt.isNotEmpty ? ' · ${article.publishedAt}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: HelavioColors.tealDark,
                    ),
                  ),
                ),
                IconButton(
                  key: ValueKey('article-save-$idKey'),
                  tooltip: saved ? 'Hapus simpanan' : 'Simpan artikel',
                  onPressed: () => _toggleSaved(article),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: Icon(
                    saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: saved ? HelavioColors.tealDark : HelavioColors.muted,
                    size: 21,
                  ),
                ),
                IconButton(
                  key: ValueKey('article-more-$idKey'),
                  tooltip: 'Opsi artikel',
                  onPressed: () => _more(article),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    color: HelavioColors.muted,
                    size: 21,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArticleTile(HealthArticle article) {
    final saved = _saved.contains(_key(article));
    final idKey = article.id?.toString() ?? article.title;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: HelavioColors.cardShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              key: ValueKey('article-open-$idKey'),
              onTap: () => _openArticle(article),
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
                child: Row(
                  children: [
                    HelavioHero(
                      tag: _heroTagFor(article),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          width: 84,
                          height: 84,
                          child: _buildArticleImage(
                            article.imageUrl,
                            iconSize: 28,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            article.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: HelavioColors.tealDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            article.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              height: 1.32,
                              fontWeight: FontWeight.w800,
                              color: HelavioColors.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${_readMinutes(article)}${article.publishedAt.isNotEmpty ? ' · ${article.publishedAt}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: HelavioColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                key: ValueKey('article-save-$idKey'),
                tooltip: saved ? 'Hapus simpanan' : 'Simpan artikel',
                onPressed: () => _toggleSaved(article),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  saved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: saved ? HelavioColors.tealDark : HelavioColors.muted,
                  size: 20,
                ),
              ),
              IconButton(
                key: ValueKey('article-more-$idKey'),
                tooltip: 'Opsi artikel',
                onPressed: () => _more(article),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(
                  Icons.more_horiz_rounded,
                  color: HelavioColors.muted,
                  size: 20,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildArticleImage(String url, {required double iconSize}) {
    if (url.isEmpty) {
      return Container(
        color: HelavioColors.softTint,
        child: Icon(
          Icons.article_outlined,
          size: iconSize,
          color: HelavioColors.tealDark,
        ),
      );
    }
    if (url.startsWith('assets/')) {
      return Image.asset(url, fit: BoxFit.cover);
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: HelavioColors.softTint,
        child: Icon(
          Icons.article_outlined,
          size: iconSize,
          color: HelavioColors.tealDark,
        ),
      ),
    );
  }

  Widget _buildStateBox({
    required IconData icon,
    required String title,
    required String subtitle,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(
              color: HelavioColors.softTint,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 26, color: HelavioColors.tealDark),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: HelavioColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: HelavioColors.muted,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: HelavioColors.tealDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(actionLabel),
            ),
          ],
        ],
      ),
    );
  }
}
