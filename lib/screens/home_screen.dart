import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../models/health_article.dart';
import '../services/api_service.dart';
import '../widgets/helavio_ui.dart';
import '../widgets/helavio_feature_icon.dart';
import '../widgets/helavio_home_skeleton.dart';
import '../widgets/helavio_customer_service.dart';
import '../widgets/helavio_shared_transition.dart';
import 'alice_ai_screen.dart';
import 'article_detail_screen.dart';
import 'atur_fitur_screen.dart';
import 'explore_screen.dart';
import 'faskes_terdekat_screen.dart';
import 'pesan_masuk_screen.dart';

class HomeScreen extends StatefulWidget {
  final Future<List<dynamic>> Function()? loadArticles;
  final Future<Map<String, dynamic>?> Function()? loadUser;
  final Future<List<DoctorOption>> Function()? loadDoctors;
  final Future<Map<String, dynamic>> Function()? loadAliceUsage;
  final String? greeting;
  final VoidCallback? onNotifications;
  final int unreadNotifications;
  const HomeScreen({
    super.key,
    this.loadArticles,
    this.loadUser,
    this.loadDoctors,
    this.loadAliceUsage,
    this.greeting,
    this.onNotifications,
    this.unreadNotifications = 0,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _api = ApiService();
  final _search = TextEditingController();
  List<HealthArticle> _articles = [];
  List<DoctorOption> _doctors = [];
  List<String> _favoriteFeatures = List<String>.from(
    AturFiturScreen.defaultFavorites,
  );
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _aliceUsage;
  bool _loading = true;
  bool _failed = false;
  bool _userLoading = true;
  bool _doctorsLoading = false;
  bool _requestActive = false;
  bool get _showSkeleton => _loading && _articles.isEmpty;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _load();
  }

  Future<void> _loadFavorites() async {
    final loaded = await AturFiturScreen.loadFavorites();
    if (!mounted) return;
    setState(() => _favoriteFeatures = loaded);
  }

  Future<void> _load() async {
    if (_requestActive) return;
    _requestActive = true;
    if (mounted) {
      setState(() {
        _loading = true;
        _failed = false;
      });
    }
    try {
      // Account, favorites, doctors, AI usage, and articles resolve independently.
      _loadFavorites();
      _loadAccount();
      if (widget.loadAliceUsage != null || widget.loadArticles == null) {
        _loadAliceUsage();
      }
      if (widget.loadDoctors != null || widget.loadArticles == null) {
        _loadDoctors();
      }
      final articles = await (widget.loadArticles?.call() ?? _api.getArticles())
          .timeout(const Duration(seconds: 8));
      if (!mounted) return;
      setState(() {
        _articles = articles
            .whereType<Map>()
            .map(
              (item) => HealthArticle.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
        if (_articles.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Pembaruan gagal. Artikel sebelumnya tetap ditampilkan.',
              ),
            ),
          );
        }
      }
    } finally {
      _requestActive = false;
    }
  }

  Future<void> _loadAccount() async {
    try {
      final user = await (widget.loadUser?.call() ?? _api.getSavedUser())
          .timeout(const Duration(seconds: 8));
      if (mounted) setState(() => _user = user);
    } catch (_) {
      // Keep cached account data, or the existing unavailable-value dashes.
    } finally {
      if (mounted) setState(() => _userLoading = false);
    }
  }

  Future<void> _loadAliceUsage() async {
    try {
      final usage =
          await (widget.loadAliceUsage?.call() ?? _api.getAliceUsage()).timeout(
            const Duration(seconds: 6),
          );
      if (mounted && usage.isNotEmpty) {
        setState(() => _aliceUsage = usage);
      }
    } catch (_) {}
  }

  Future<void> _openAliceFromUsageCard() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AliceAiScreen()),
    );
    if (mounted) {
      _loadAliceUsage();
    }
  }

  Future<void> _loadDoctors() async {
    if (mounted) {
      setState(() => _doctorsLoading = true);
    }
    try {
      if (widget.loadDoctors != null) {
        final parsed = await widget.loadDoctors!().timeout(
          const Duration(seconds: 6),
        );
        if (!mounted) return;
        setState(() => _doctors = parsed);
        return;
      }
      final res = await _api.getDoctors().timeout(const Duration(seconds: 6));
      if (!mounted) return;
      if (res['success'] == true && res['data'] is Map) {
        final data = Map<String, dynamic>.from(res['data'] as Map);
        final raw = data['doctors'] is List ? data['doctors'] as List : const [];
        final parsed = raw
            .whereType<Map>()
            .map((d) => DoctorOption.fromJson(Map<String, dynamic>.from(d)))
            .toList();
        setState(() => _doctors = parsed);
      } else {
        setState(() => _doctors = []);
      }
    } catch (_) {
      if (mounted && _doctors.isEmpty) {
        setState(() => _doctors = []);
      }
    } finally {
      if (mounted) {
        setState(() => _doctorsLoading = false);
      }
    }
  }

  String _string(dynamic value, [String fallback = '']) {
    if (value is Map) return _string(value['name'] ?? value['title'], fallback);
    return value == null || value.toString().trim().isEmpty
        ? fallback
        : value.toString();
  }

  void _articlesPage([String query = '']) => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => ExploreScreen(initialQuery: query)),
  );

  String _articleHeroTag(int index) {
    final data = _articles[index];
    final idKey = data.id?.toString() ?? data.title;
    return 'home-article-$index-$idKey';
  }

  void _openArticle(int index) {
    if (index >= _articles.length) return;
    final data = _articles[index];
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ArticleDetailScreen(
          articleId: data.id,
          title: data.title,
          imageUrl: data.imageUrl,
          category: data.category,
          readTime: data.publishedAt,
          content: data.content,
          author: data.author,
          publishedAt: data.publishedAt,
          heroTag: _articleHeroTag(index),
        ),
      ),
    );
  }

  String _title(int index) => _articles[index].title;

  Widget _image(int index) {
    final fallback = const ColoredBox(
      color: Color(0xFFE7F4F1),
      child: Center(
        child: Icon(Icons.article_outlined, color: helavioTeal, size: 36),
      ),
    );
    final url = _articles[index].imageUrl;
    return url.isNotEmpty
        ? Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback,
          )
        : fallback;
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari Helavio?'),
        content: const Text('Kamu bisa masuk kembali kapan saja.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<AuthProvider>().logout();
    }
  }

  Future<void> _openAturFitur() async {
    final updated = await Navigator.push<List<String>>(
      context,
      MaterialPageRoute<List<String>>(
        builder: (_) =>
            AturFiturScreen(onNotifications: widget.onNotifications),
      ),
    );
    if (!mounted) return;
    if (updated != null && updated.length == 4) {
      setState(() => _favoriteFeatures = List<String>.from(updated));
    } else {
      await _loadFavorites();
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemStatusBarContrastEnforced: false,
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final scale = constraints.maxWidth / 393;
        final topInset = MediaQuery.paddingOf(context).top;
        return ColoredBox(
          color: const Color(0xFFF4F8F7),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: -131 * scale,
                height: 308 * scale + topInset,
                child: DecoratedBox(
                  key: const ValueKey('helavio-edge-header'),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18 * scale),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF0B6357), Color(0xFF0F796B)],
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final scale = constraints.maxWidth / 393;
                    final header = _scaled(377, scale, _header());
                    // Keep the header fixed like the Figma scroll frame; on landscape allow
                    // the whole content to scroll so none of the actions become unreachable.
                    if (constraints.maxHeight < 470 * scale) {
                      return SingleChildScrollView(
                        child: Column(
                          children: [
                            header,
                            _scaled(724, scale, _revealedContent()),
                          ],
                        ),
                      );
                    }
                    return Column(
                      children: [
                        header,
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: _load,
                            child: SingleChildScrollView(
                              key: const ValueKey('helavio-content-scroll'),
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.only(bottom: 92),
                              child: _scaled(724, scale, _revealedContent()),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _scaled(double height, double scale, Widget child) => SizedBox(
    width: 393 * scale,
    height: height * scale,
    child: FittedBox(
      alignment: Alignment.topCenter,
      child: SizedBox(width: 393, height: height, child: child),
    ),
  );

  Widget _box(
    double x,
    double y,
    double w,
    double h,
    Color color,
    double radius, {
    List<BoxShadow>? shadows,
    Border? border,
  }) => helavioAt(
    x,
    y,
    w,
    h,
    Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: shadows,
        border: border,
      ),
    ),
  );
  Widget _text(
    String text,
    double x,
    double y,
    double w,
    double h,
    double size, {
    Color color = Colors.black,
    FontWeight weight = FontWeight.w500,
  }) => helavioAt(
    x,
    y,
    w,
    h,
    helavioText(text, size, color: color, weight: weight),
  );
  Widget _asset(String name, double x, double y, double w, double h) =>
      helavioAt(x, y, w, h, helavioSvg(name));
  Widget _tap(
    String name,
    double x,
    double y,
    double w,
    double h,
    VoidCallback action,
  ) => helavioAt(
    x,
    y,
    w,
    h,
    Semantics(
      button: true,
      label: name,
      child: InkWell(
        key: ValueKey('helavio-$name'),
        onTap: action,
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  );

  Widget _header() {
    final hour = DateTime.now().hour;
    final greeting =
        widget.greeting ??
        (hour < 11
            ? 'Selamat pagi,'
            : hour < 15
            ? 'Selamat siang,'
            : hour < 18
            ? 'Selamat sore,'
            : 'Selamat malam,');
    final name = _string(_user?['name'] ?? _user?['fullname'], 'Pengguna');
    const slotXs = [56.0, 139.0, 222.0, 305.0];
    final shortcuts = List.generate(4, (i) {
      final id = i < _favoriteFeatures.length
          ? _favoriteFeatures[i]
          : AturFiturScreen.defaultFavorites[i];
      return (i, slotXs[i], AturFiturScreen.byId(id));
    });
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        helavioAt(
          13,
          20,
          40,
          15,
          Text(
            'Helavio',
            style: const TextStyle(
              fontFamily: 'Tilt Warp',
              fontSize: 9,
              color: Colors.white,
              shadows: [Shadow(color: Color(0x40000000), blurRadius: 4)],
            ),
          ),
        ),
        _text(
          greeting,
          62,
          16,
          175,
          16,
          12,
          color: Colors.white,
          weight: FontWeight.w400,
        ),
        _text(
          name,
          62,
          31,
          175,
          17,
          13,
          color: Colors.white,
          weight: FontWeight.w600,
        ),
        _asset('header_bell', 279, 23, 25, 25),
        _asset('header_help', 316.5, 23, 25, 25),
        _asset('header_circle', 354, 23, 25, 25),
        _asset('header_exit', 359.208, 27.982, 14.8542, 15.0376),
        if (widget.unreadNotifications > 0) ...[
          _asset('notification_badge', 296, 20, 10, 10),
          helavioAt(
            296,
            21,
            10,
            8,
            Center(
              child: helavioText(
                widget.unreadNotifications > 9
                    ? '9+'
                    : '${widget.unreadNotifications}',
                5,
                color: Colors.white,
                weight: FontWeight.w700,
              ),
            ),
          ),
        ],
        _tap('Notifikasi', 272, 14, 37, 44, widget.onNotifications ?? () {}),
        _tap(
          'Bantuan',
          310,
          14,
          37,
          44,
          () => showHelavioCustomerService(context),
        ),
        _tap('Keluar', 348, 14, 39, 44, _logout),
        _box(
          27,
          226,
          348,
          95,
          // Figma's translucent teal over white, composited to keep the native
          // box shadow from showing through the face of the banner.
          const Color(0xFFC1DCD9),
          15,
          shadows: const [
            BoxShadow(
              color: Color(0x80000000),
              offset: Offset(0, 4),
              blurRadius: 10.6,
              spreadRadius: -3,
            ),
          ],
        ),
        _box(
          26,
          68,
          349,
          205,
          Colors.white,
          15,
          shadows: const [
            BoxShadow(
              color: Color(0x80000000),
              offset: Offset(0, 4),
              blurRadius: 10.6,
              spreadRadius: -3,
            ),
          ],
        ),
        helavioAt(
          38,
          81,
          324,
          99,
          _buildAliceUsageCard(),
        ),
        for (final item in shortcuts) ...[
          helavioAt(
            item.$2,
            195,
            40,
            40,
            HelavioFeatureIcon(
              key: ValueKey('helavio-feature-icon-${item.$1}'),
              index: item.$1,
              featureId: item.$3.id,
            ),
          ),
          helavioAt(
            item.$2 - 18,
            239,
            76,
            26,
            Center(
              child: Text(
                item.$3.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 8.8,
                  height: 1.15,
                  color: Colors.black,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          _tap(
            item.$3.label,
            item.$2 - 16,
            190,
            72,
            76,
            () => AturFiturScreen.openFeature(
              context,
              item.$3.id,
              onNotifications: widget.onNotifications,
            ),
          ),
        ],
        _box(40, 290, 4, 10, helavioTeal, 6),
        _box(40, 302, 4, 4, const Color(0x820F796B), 6),
        _box(53, 288, 19, 19, const Color(0xA80F796B), 5),
        _asset('maps', 55, 290, 15, 15),
        _text(
          'Jadi lebih mudah mencari rumah sakit atau klinik terdekat',
          81,
          288,
          232,
          10,
          7,
          color: helavioTeal,
        ),
        _text(
          'Akurat dan juga mudah digunakan',
          81,
          299,
          230,
          10,
          7,
          color: const Color(0xFF535353),
        ),
        helavioAt(
          318,
          294,
          32,
          10,
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: helavioText(
              'Klik disini',
              7,
              color: helavioTeal,
              weight: FontWeight.w400,
              lines: 1,
            ),
          ),
        ),
        _asset('banner_arrow', 355.75, 294.75, 5.5, 6.5),
        _tap(
          'Fasilitas kesehatan terdekat',
          27,
          273,
          349,
          48,
          () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => const FaskesTerdekatScreen(),
            ),
          ),
        ),
        _box(
          27,
          335,
          232,
          38,
          const Color(0xFFF2F2F2),
          45,
          shadows: const [
            BoxShadow(
              color: Color(0x40000000),
              offset: Offset(0, 2),
              blurRadius: 5.3,
              spreadRadius: 1,
            ),
          ],
        ),
        _asset('search_oct3', 43.6, 347, 13.7468, 14),
        helavioAt(
          82,
          335,
          171,
          38,
          TextField(
            key: const ValueKey('helavio-search'),
            controller: _search,
            onSubmitted: _articlesPage,
            textInputAction: TextInputAction.search,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: helavioTeal,
            ),
            decoration: const InputDecoration(
              hintText: 'Cari penyakit',
              hintStyle: TextStyle(fontSize: 11, color: helavioTeal),
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        _box(
          274,
          335,
          101,
          38,
          const Color(0xFFE3F2EF),
          45,
        ),
        _asset('ellipse39', 288, 344, 20, 20),
        _asset('mdi_book_edit1', 292, 348, 12, 12),
        _text(
          'Atur fitur',
          314,
          348,
          53,
          13,
          10,
          color: const Color(0xFF0F6055),
          weight: FontWeight.w700,
        ),
        _tap(
          'Atur fitur',
          274,
          335,
          101,
          38,
          _openAturFitur,
        ),
      ],
    );
  }

  Widget _revealedContent() => AnimatedSwitcher(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : homeRevealDuration,
    child: KeyedSubtree(key: ValueKey(_showSkeleton), child: _content()),
  );

  Widget _content() => Stack(
    children: [
      if (_showSkeleton)
        helavioAt(0, 0, 393, 444, const HelavioHomeSkeleton())
      else ...[
        _text('Artikel Terbaru', 26, 10, 200, 18, 13, weight: FontWeight.w700),
        if (_loading)
          const Positioned(
            left: 354,
            top: 10,
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        if (_articles.isNotEmpty)
          helavioAt(
            26,
            44,
            349,
            151,
            HelavioHero(
              tag: _articleHeroTag(0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: _image(0),
              ),
            ),
          ),
        if (_articles.isNotEmpty)
          helavioAt(26, 201, 349, 29, helavioText(_title(0), 11, lines: 2)),
        if (_articles.isEmpty && !_loading)
          helavioAt(
            26,
            44,
            349,
            151,
            Center(
              child: helavioText(
                _failed
                    ? 'Artikel gagal dimuat. Tarik ke bawah untuk mencoba lagi.'
                    : 'Belum ada artikel terbit. Tambahkan melalui panel admin.',
                11,
                color: const Color(0xFF707070),
                lines: 2,
              ),
            ),
          ),
        _text(
          _articles.isNotEmpty
              ? _string(_articles.first.publishedAt, 'Baru ditambahkan')
              : _loading
              ? 'Memuat artikel…'
              : _failed
              ? 'Gagal memuat artikel'
              : 'Belum ada artikel',
          26,
          233,
          349,
          12,
          8,
          color: const Color(0xFF707070),
          weight: FontWeight.w400,
        ),
        if (_articles.isNotEmpty)
          _tap('artikel-utama', 26, 44, 349, 201, () => _openArticle(0)),
        _asset('line10', 26, 255, 349.001, 1),
        helavioAt(
          26,
          274,
          349,
          132,
          SingleChildScrollView(
            key: const ValueKey('helavio-article-carousel'),
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: [
                for (var i = 1; i < _articles.length && i <= 4; i++)
                  Padding(
                    padding: EdgeInsets.only(right: i == 4 ? 0 : 10),
                    child: _articleCard(i),
                  ),
              ],
            ),
          ),
        ),
        _text('Lihat semua', 305, 420, 50, 12, 8, color: helavioTeal),
        _asset('akar_icons_arrow_right', 357, 420, 10, 10),
        _tap('Lihat semua', 289, 407, 86, 38, () => _articlesPage()),
      ],
      _asset('line10', 26, 444, 349.001, 1),
      _text('Konsultasi Dokter', 26, 463, 240, 18, 13, weight: FontWeight.w700),
      if (_doctorsLoading && _doctors.isEmpty)
        helavioAt(26, 496, 349, 178, _buildDoctorsLoadingCard())
      else if (_doctors.isNotEmpty)
        helavioAt(
          27,
          498,
          348,
          184,
          SingleChildScrollView(
            key: const ValueKey('helavio-doctor-carousel'),
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: [
                for (var i = 0; i < _doctors.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: _doctor(_doctors[i]),
                  ),
              ],
            ),
          ),
        )
      else
        helavioAt(26, 496, 349, 178, _buildEmptyDoctorsCard()),
      _text(
        _doctors.isNotEmpty
            ? 'Dokter terverifikasi · sinkron dengan website Helavio'
            : 'Status dokter disinkronkan otomatis dari server Helavio',
        26,
        695,
        349,
        20,
        9,
        color: const Color(0xFF707070),
      ),
    ],
  );

  Widget _articleCard(int index) => SizedBox(
    width: 132,
    height: 132,
    child: GestureDetector(
      onTap: () => _openArticle(index),
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 6.5,
                    spreadRadius: 2,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: HelavioHero(
                tag: _articleHeroTag(index),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: _image(index),
                ),
              ),
            ),
          ),
          _asset('rectangle84', 0, 81, 132, 51),
          helavioAt(6, 86, 121, 42, helavioText(_title(index), 8, lines: 4)),
        ],
      ),
    ),
  );

  Widget _buildDoctorsLoadingCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCEBE8)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: helavioTeal,
            ),
          ),
          SizedBox(width: 10),
          Flexible(
            child: Text(
              'Memuat dokter terverifikasi...',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF3E5B56),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyDoctorsCard() {
    return Container(
      key: const ValueKey('helavio-doctors-empty'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCEBE8)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F5F2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.medical_services_outlined,
                  color: helavioTeal,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Belum ada dokter terverifikasi',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF10312C),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Daftar dokter akan tampil otomatis setelah akun dokter terdaftar dan disetujui admin Helavio.',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10.5,
                        height: 1.35,
                        color: Color(0xFF5F7571),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 34,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const AliceAiScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.auto_awesome_rounded, size: 14),
                    label: const Text(
                      'Tanya Alice AI',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: helavioTeal,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 34,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const PesanMasukScreen(),
                      ),
                    ),
                    icon: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 14,
                    ),
                    label: const Text(
                      'Pesan Masuk',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: helavioTeal,
                      side: const BorderSide(color: Color(0xFFBBDAD5)),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _doctor(DoctorOption doc) {
    final name = doc.name;
    final specialty = doc.specialty.isNotEmpty ? doc.specialty : 'Dokter Umum';
    return SizedBox(
      width: 146,
      height: 184,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE0EEEC)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F000000),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
            ),
          ),
          helavioAt(
            6,
            7,
            134,
            92,
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFE7F6F3), Color(0xFFCDE9E3)],
                ),
              ),
              child: Center(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: helavioTeal,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    doc.initials,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
          _text(name, 8, 106, 130, 14, 10.5, weight: FontWeight.w700),
          _text(
            specialty,
            8,
            122,
            130,
            11,
            8,
            color: const Color(0xFF6B7E7A),
          ),
          helavioAt(
            8,
            136,
            74,
            15,
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFE6F5F2),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Terverifikasi',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 7.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F6055),
                ),
              ),
            ),
          ),
          _box(
            8,
            155,
            130,
            22,
            const Color(0x22178072),
            45,
            border: Border.all(color: helavioTeal),
          ),
          helavioAt(
            8,
            155,
            130,
            22,
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 11,
                  color: Color(0xFF0F6055),
                ),
                SizedBox(width: 5),
                Text(
                  'Chat Dokter',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F6055),
                  ),
                ),
              ],
            ),
          ),
          _tap(
            'Chat $name',
            0,
            0,
            146,
            184,
            () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => PesanMasukScreen(preselectedDoctorId: doc.id),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAliceUsageCard() {
    final isPremium =
        _aliceUsage?['is_premium'] == true ||
        context.watch<AuthProvider?>()?.isPremium == true;
    final planLabel = (_aliceUsage?['plan_label']?.toString().trim().isNotEmpty == true)
        ? _aliceUsage!['plan_label'].toString()
        : (isPremium ? 'Helavio Plus' : 'Gratis');

    final w5 = _aliceUsage?['window_5h'] is Map
        ? Map<String, dynamic>.from(_aliceUsage!['window_5h'] as Map)
        : <String, dynamic>{};
    final wk = _aliceUsage?['weekly'] is Map
        ? Map<String, dynamic>.from(_aliceUsage!['weekly'] as Map)
        : <String, dynamic>{};

    final default5hLimit = isPremium ? 60 : 15;
    final defaultWeeklyLimit = isPremium ? 350 : 80;

    final rem5h = (w5['remaining'] as num?)?.toInt() ?? default5hLimit;
    final lim5h = (w5['limit'] as num?)?.toInt() ?? default5hLimit;
    final pct5h = (w5['percent_remaining'] as num?)?.toInt() ?? 100;
    final reset5h = (w5['reset_label'] ?? 'Siap dipakai').toString();

    final remWk = (wk['remaining'] as num?)?.toInt() ?? defaultWeeklyLimit;
    final limWk = (wk['limit'] as num?)?.toInt() ?? defaultWeeklyLimit;
    final pctWk = (wk['percent_remaining'] as num?)?.toInt() ?? 100;
    final resetWk = (wk['reset_label'] ?? 'Kuota penuh').toString();

    return Material(
      key: const ValueKey('home-alice-usage-card'),
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: _openAliceFromUsageCard,
        borderRadius: BorderRadius.circular(13),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0A5E52), Color(0xFF0F796B)],
            ),
          ),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    padding: const EdgeInsets.all(3.5),
                    child: SvgPicture.asset(
                      helavioAsset('mdi_face_woman'),
                      colorFilter: const ColorFilter.mode(
                        Colors.white,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  const Expanded(
                    child: Text(
                      'Kuota Alice AI',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      planLabel,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 14,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ],
              ),
              if (_userLoading && _aliceUsage == null)
                const Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: SizedBox.expand(
                      child: HelavioHomeSkeleton(balance: true),
                    ),
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: _buildUsageMeter(
                        label: 'Sesi 5 Jam',
                        percent: pct5h,
                        detail: '$rem5h/$lim5h · $reset5h',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildUsageMeter(
                        label: 'Mingguan',
                        percent: pctWk,
                        detail: '$remWk/$limWk · $resetWk',
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUsageMeter({
    required String label,
    required int percent,
    required String detail,
  }) {
    final clamped = percent.clamp(0, 100);
    final barColor = clamped <= 15
        ? const Color(0xFFFCA5A5)
        : (clamped <= 35 ? const Color(0xFFFDE68A) : const Color(0xFF99F6E4));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 8.8,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.84),
              ),
            ),
            Text(
              '$clamped%',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 5.5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: Colors.white.withValues(alpha: 0.20)),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: clamped / 100.0,
                  child: ColoredBox(color: barColor),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          detail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 7.8,
            fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.78),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }
}
