import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../models/health_article.dart';
import '../widgets/helavio_ui.dart';
import 'article_detail_screen.dart';

/// Figma 170:7. Feed imagery and copy always come from the articles API.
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
  bool _loading = true, _error = false, _savedOnly = false, _listOnly = false;
  bool _saving = false;
  String _category = 'Semua Artikel';
  _ArticleOrder _order = _ArticleOrder.newest;
  static const _categories = [
    'Semua Artikel',
    'Bayi',
    'Lansia',
    'Dewasa',
    'Remaja',
  ];

  @override
  void initState() {
    super.initState();
    _search.text = widget.initialQuery;
    _loadSaved();
    _loadData();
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
        _saved.addAll(prefs.getStringList(key) ?? []);
      });
    } catch (_) {
      /* Reading articles remains possible without preferences. */
    }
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
      final d = int.tryParse(parts[0]),
          m = int.tryParse(parts[1]),
          y = int.tryParse(parts[2]);
      if (d != null && m != null && y != null) return DateTime(y, m, d);
    }
    return DateTime.tryParse(value);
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
      final ad = _date(a.publishedAt), bd = _date(b.publishedAt);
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
    final key = _key(article), before = _saved.contains(_key(article));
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

  void _openArticle(HealthArticle article) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ArticleDetailScreen(
        title: article.title,
        imageUrl: article.imageUrl,
        category: article.category,
        readTime: article.publishedAt,
        content: article.content,
        author: article.author,
        publishedAt: article.publishedAt,
      ),
    ),
  );

  Future<void> _sort() async {
    final chosen = await showModalBottomSheet<_ArticleOrder>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Urutkan artikel',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            for (final option in _ArticleOrder.values)
              ListTile(
                title: Text(['Terbaru', 'Terlama', 'Judul A–Z'][option.index]),
                trailing: option == _order
                    ? const Icon(Icons.check, color: helavioTeal)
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
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text('Pengaturan Artikel'),
              subtitle: Text('Artikel tersimpan disimpan di perangkat ini.'),
            ),
            ListTile(
              title: const Text('Semua artikel'),
              trailing: !_savedOnly ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(context, false),
            ),
            ListTile(
              title: const Text('Artikel tersimpan'),
              trailing: _savedOnly ? const Icon(Icons.check) : null,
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
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                article.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ListTile(
              title: const Text('Baca artikel'),
              onTap: () => Navigator.pop(context, 0),
            ),
            ListTile(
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

  Widget _svg(String name) =>
      SvgPicture.asset('assets/figma/articles_$name.svg');
  Widget _canvas(double width, double height, double scale, Widget child) =>
      SizedBox(
        width: width * scale,
        height: height * scale,
        child: FittedBox(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, height: height, child: child),
        ),
      );
  LinearGradient _gradient(double width, double height) {
    final angle = 239.69554198764914 * math.pi / 180;
    final dx = math.sin(angle), dy = -math.cos(angle);
    final length = width * dx.abs() + height * dy.abs();
    const teal = Color(0xFF3DAD9E), mint = Color(0xFF00D0B4);
    return LinearGradient(
      begin: Alignment(-dx * length / width, -dy * length / height),
      end: Alignment(dx * length / width, dy * length / height),
      colors: [
        teal,
        teal,
        Color.lerp(teal, mint, (1 - .43435) / (1.0364 - .43435))!,
      ],
      stops: const [0, .43435, 1],
    );
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
    child: Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, box) {
          final scale = box.maxWidth / 393;
          final top = MediaQuery.paddingOf(context).top;
          final articles = _visible;
          return Column(
            children: [
              SizedBox(
                height: top + 97 * scale,
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: -194 * scale,
                      height: top + 291 * scale,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: _gradient(box.maxWidth, top + 291 * scale),
                        ),
                      ),
                    ),
                    Positioned(
                      top: top,
                      left: 0,
                      child: _canvas(393, 97, scale, _header()),
                    ),
                  ],
                ),
              ),
              _canvas(393, 71, scale, _searchBar()),
              Expanded(
                child: RefreshIndicator(
                  color: helavioTeal,
                  onRefresh: _loadData,
                  child: _loading && _articles.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(
                              height: 260,
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: helavioTeal,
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
                          padding: EdgeInsets.only(
                            top: 8 * scale,
                            bottom: 28 * scale,
                          ),
                          children: [
                            Padding(
                              padding: EdgeInsets.only(
                                left: 18 * scale,
                                bottom: 18 * scale,
                              ),
                              child: helavioText(
                                _savedOnly
                                    ? 'Artikel Tersimpan'
                                    : 'Artikel Terbaru',
                                13 * scale,
                                weight: FontWeight.w700,
                              ),
                            ),
                            if (_loading)
                              const LinearProgressIndicator(color: helavioTeal),
                            if (_error)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                child: Column(
                                  children: [
                                    const Text(
                                      'Artikel gagal dimuat. Periksa koneksi server.',
                                      textAlign: TextAlign.center,
                                    ),
                                    TextButton(
                                      onPressed: _loadData,
                                      child: const Text('Coba lagi'),
                                    ),
                                  ],
                                ),
                              ),
                            if (articles.isEmpty && !_error)
                              SizedBox(
                                height: 240,
                                child: Center(
                                  child: Text(
                                    _savedOnly
                                        ? 'Belum ada artikel tersimpan yang cocok.'
                                        : _articles.isEmpty
                                        ? 'Belum ada artikel terbit.'
                                        : 'Artikel tidak ditemukan.',
                                  ),
                                ),
                              ),
                            ..._feed(articles, scale),
                          ],
                        ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _header() => Stack(
    children: [
      helavioAt(
        164,
        23,
        70,
        22,
        helavioText(
          'Artikel',
          14,
          color: Colors.white,
          weight: FontWeight.w700,
        ),
      ),
      helavioAt(
        16,
        9,
        44,
        44,
        IconButton(
          tooltip: 'Kembali',
          onPressed: widget.onBack ?? () => Navigator.maybePop(context),
          icon: _svg('back'),
        ),
      ),
      helavioAt(
        333,
        9,
        44,
        44,
        IconButton(
          tooltip: 'Pengaturan artikel',
          onPressed: _settings,
          icon: SizedBox(
            width: 25,
            height: 25,
            child: Stack(
              alignment: Alignment.center,
              children: [_svg('settings_circle'), _svg('settings')],
            ),
          ),
        ),
      ),
      Positioned(
        left: 18,
        right: 0,
        top: 54,
        height: 43,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(right: 16),
          itemCount: _categories.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (context, index) {
            final label = _categories[index], selected = label == _category;
            return Semantics(
              selected: selected,
              button: true,
              child: GestureDetector(
                key: ValueKey('article-category-$label'),
                onTap: () => setState(() => _category = label),
                child: SizedBox(
                  width: index == 0 ? 96 : 81,
                  child: Center(
                    child: Container(
                      height: 29,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? Colors.white
                            : const Color(0xFF0F6055),
                        borderRadius: BorderRadius.circular(55),
                      ),
                      child: helavioText(
                        label,
                        10,
                        color: selected
                            ? const Color(0xFF0F6055)
                            : Colors.white,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ],
  );
  Widget _searchBar() => Stack(
    children: [
      helavioAt(
        16,
        16,
        232,
        38,
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFE0E0E0),
            borderRadius: BorderRadius.circular(45),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40000000),
                offset: Offset(0, 2),
                blurRadius: 5.3,
                spreadRadius: 1,
              ),
            ],
          ),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            key: const ValueKey('article-search'),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: helavioTeal,
            ),
            decoration: InputDecoration(
              hintText: 'Cari penyakit',
              hintStyle: const TextStyle(fontSize: 11, color: helavioTeal),
              isDense: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              prefixIcon: Center(widthFactor: 1, child: _svg('search')),
              prefixIconConstraints: const BoxConstraints.tightFor(width: 55),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      icon: const Icon(Icons.close, size: 14),
                      onPressed: () => setState(_search.clear),
                    ),
            ),
          ),
        ),
      ),
      helavioAt(
        268,
        13,
        101,
        44,
        Semantics(
          button: true,
          label: 'Urutkan',
          child: InkWell(
            onTap: _sort,
            child: Center(
              child: Container(
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0x57178072),
                  border: Border.all(color: helavioTeal),
                  borderRadius: BorderRadius.circular(45),
                ),
                child: Stack(
                  children: [
                    helavioAt(13, 8, 20, 20, _svg('sort_circle')),
                    helavioAt(
                      17,
                      10,
                      16,
                      16,
                      Transform.rotate(angle: math.pi / 2, child: _svg('sort')),
                    ),
                    helavioAt(
                      39,
                      11,
                      52,
                      18,
                      helavioText(
                        'Urutkan',
                        10,
                        color: const Color(0xFF0F6055),
                        weight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
  List<Widget> _feed(List<HealthArticle> articles, double scale) {
    final widgets = <Widget>[];
    var index = 0;
    while (index < articles.length) {
      widgets.add(
        Padding(
          padding: EdgeInsets.only(left: 18 * scale, right: 26 * scale),
          child: _canvas(349, 236, scale, _large(articles[index++])),
        ),
      );
      widgets.add(_divider(scale));
      if (_listOnly) continue;
      if (index < articles.length) {
        final end = math.min(index + 4, articles.length);
        widgets.add(
          _carousel(articles.sublist(index, end), scale, compact: true),
        );
        index = end;
        widgets.add(_divider(scale));
      }
      if (index < articles.length) {
        final end = math.min(index + 2, articles.length);
        widgets.add(
          _carousel(articles.sublist(index, end), scale, compact: false),
        );
        index = end;
        widgets.add(_divider(scale));
      }
    }
    return widgets;
  }

  Widget _divider(double scale) => Padding(
    padding: EdgeInsets.fromLTRB(18 * scale, 0, 26 * scale, 14 * scale),
    child: _canvas(349.001, 1, scale, _svg('line')),
  );
  Widget _picture(HealthArticle article) {
    final placeholder = ColoredBox(
      color: const Color(0xFFE7F4F1),
      child: const Center(
        child: Icon(Icons.article_outlined, color: helavioTeal, size: 32),
      ),
    );
    if (article.imageUrl.isEmpty) return placeholder;
    if (article.imageUrl.startsWith('assets/')) {
      return Image.asset(
        article.imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      );
    }
    return Image.network(
      article.imageUrl,
      fit: BoxFit.cover,
      cacheWidth: 1050,
      errorBuilder: (_, _, _) => placeholder,
      loadingBuilder: (_, child, progress) =>
          progress == null ? child : placeholder,
    );
  }

  Widget _large(HealthArticle article) => Stack(
    children: [
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        height: 185,
        child: InkWell(
          key: ValueKey('article-open-${_key(article)}'),
          onTap: () => _openArticle(article),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 349,
                height: 151,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: _picture(article),
                ),
              ),
              const SizedBox(height: 6),
              helavioText(article.title, 11, lines: 2),
            ],
          ),
        ),
      ),
      helavioAt(
        0,
        189,
        270,
        20,
        helavioText(article.publishedAt, 8, color: const Color(0xFF707070)),
      ),
      ..._actions(article, 349, 185),
    ],
  );
  List<Widget> _actions(HealthArticle article, double width, double y) => [
    helavioAt(
      width - 100,
      y,
      48,
      48,
      IconButton(
        key: ValueKey('article-save-${_key(article)}'),
        tooltip: _saved.contains(_key(article))
            ? 'Hapus dari tersimpan'
            : 'Simpan artikel',
        padding: EdgeInsets.zero,
        onPressed: () => _toggleSaved(article),
        icon: _saved.contains(_key(article))
            ? const Icon(Icons.bookmark_added, color: helavioTeal, size: 16)
            : SizedBox(
                width: 16,
                height: 16,
                child: FittedBox(child: _svg('bookmark')),
              ),
      ),
    ),
    helavioAt(
      width - 48,
      y,
      48,
      48,
      IconButton(
        key: ValueKey('article-more-${_key(article)}'),
        tooltip: 'Opsi artikel',
        padding: EdgeInsets.zero,
        onPressed: () => _more(article),
        icon: SizedBox(
          width: 16,
          height: 16,
          child: FittedBox(child: _svg('more')),
        ),
      ),
    ),
  ];
  Widget _carousel(
    List<HealthArticle> articles,
    double scale, {
    required bool compact,
  }) => Column(
    children: [
      SizedBox(
        height: (compact ? 132 : 127) * scale + 8 * scale,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: EdgeInsets.fromLTRB(
            18 * scale,
            4 * scale,
            26 * scale,
            4 * scale,
          ),
          itemCount: articles.length,
          separatorBuilder: (_, _) => SizedBox(width: 10 * scale),
          itemBuilder: (_, index) => _canvas(
            compact ? 132 : 306,
            compact ? 132 : 127,
            scale,
            _tile(articles[index], compact: compact),
          ),
        ),
      ),
      if (compact)
        Padding(
          padding: EdgeInsets.only(right: 26 * scale),
          child: Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const ValueKey('articles-see-all'),
              style: TextButton.styleFrom(
                minimumSize: Size(0, 34 * scale),
                padding: EdgeInsets.symmetric(horizontal: 8 * scale),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => setState(() => _listOnly = true),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  helavioText('Lihat semua', 8 * scale, color: helavioTeal),
                  SizedBox(width: 8 * scale),
                  _canvas(10, 10, scale, _svg('arrow')),
                ],
              ),
            ),
          ),
        )
      else
        SizedBox(height: 10 * scale),
    ],
  );
  Widget _tile(HealthArticle article, {required bool compact}) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(compact ? 6 : 5),
      boxShadow: const [
        BoxShadow(
          color: Color(0x40000000),
          blurRadius: 6.5,
          spreadRadius: 2,
          offset: Offset(0, 1),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned.fill(
          child: InkWell(
            key: ValueKey('article-open-${_key(article)}'),
            onTap: () => _openArticle(article),
            child: compact
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Stack(
                      children: [
                        Positioned.fill(child: _picture(article)),
                        helavioAt(0, 81, 132, 51, _svg('tile_overlay')),
                        helavioAt(
                          6,
                          86,
                          121,
                          42,
                          helavioText(article.title, 8, lines: 4),
                        ),
                      ],
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.fromLTRB(11, 14, 11, 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        helavioText(
                          'Ditulis oleh : ${article.author}',
                          7,
                          color: const Color(0xFF707070),
                          lines: 1,
                        ),
                        const SizedBox(height: 4),
                        helavioText(
                          article.title,
                          8,
                          weight: FontWeight.w700,
                          lines: 4,
                        ),
                      ],
                    ),
                  ),
          ),
        ),
        if (!compact) ...[
          helavioAt(
            11,
            85,
            224,
            16,
            helavioText(article.publishedAt, 7, color: const Color(0xFF707070)),
          ),
          ..._actions(article, 306, 78),
        ],
      ],
    ),
  );
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }
}
