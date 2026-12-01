import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../models/health_article.dart';
import '../services/api_service.dart';
import '../widgets/helavio_ui.dart';
import '../widgets/helavio_feature_icon.dart';
import '../widgets/helavio_home_skeleton.dart';
import '../widgets/helavio_customer_service.dart';
import 'article_detail_screen.dart';
import 'atur_fitur_screen.dart';
import 'category_screen.dart';
import 'explore_screen.dart';
import 'faskes_terdekat_screen.dart';
import 'keluhan_screen.dart';
import 'pesan_masuk_screen.dart';
import 'premium_plans_screen.dart';

class HomeScreen extends StatefulWidget {
  final Future<List<dynamic>> Function()? loadArticles;
  final Future<Map<String, dynamic>?> Function()? loadUser;
  final String? greeting;
  final VoidCallback? onNotifications;
  final int unreadNotifications;
  const HomeScreen({
    super.key,
    this.loadArticles,
    this.loadUser,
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
  Map<String, dynamic>? _user;
  bool _loading = true;
  bool _failed = false;
  bool _userLoading = true;
  bool _requestActive = false;
  bool get _showSkeleton => _loading && _articles.isEmpty;

  @override
  void initState() {
    super.initState();
    _load();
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
      // Account, doctors, and articles resolve independently; neither can hang the other.
      _loadAccount();
      if (widget.loadArticles == null) {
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

  Future<void> _loadDoctors() async {
    try {
      final res = await _api.getDoctors().timeout(const Duration(seconds: 6));
      if (!mounted) return;
      if (res['success'] == true && res['data'] is Map) {
        final data = Map<String, dynamic>.from(res['data'] as Map);
        final raw = data['doctors'] is List ? data['doctors'] as List : const [];
        final parsed = raw
            .whereType<Map>()
            .map((d) => DoctorOption.fromJson(Map<String, dynamic>.from(d)))
            .toList();
        if (parsed.isNotEmpty) {
          setState(() => _doctors = parsed);
        }
      }
    } catch (_) {
      // Keep default layout cards when offline or unauthenticated.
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

  void _openArticle(int index) {
    if (index >= _articles.length) return;
    final data = _articles[index];
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ArticleDetailScreen(
          title: data.title,
          imageUrl: data.imageUrl,
          category: data.category,
          readTime: data.publishedAt,
          content: data.content,
          author: data.author,
          publishedAt: data.publishedAt,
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

  void _quickAction(int index) {
    if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const KeluhanScreen()),
      );
    } else if (index == 0) {
      Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const CategoryScreen()),
      );
    } else if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const PesanMasukScreen()),
      );
    } else if (index == 3) {
      Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const PremiumPlansScreen()),
      );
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
    // No fabricated token balance while the token API is unavailable.
    final tokens = _string(_user?['token_balance'], '—');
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
        _box(38, 81, 324, 99, helavioTeal, 11),
        _text('Saldo dimiliki', 51, 93, 130, 12, 9, color: Colors.white),
        if (!_userLoading)
          _text(
            _string(_user?['balance_display'], '—'),
            51,
            111,
            200,
            20,
            15,
            color: Colors.white,
            weight: FontWeight.w800,
          ),
        _text(
          'Sisa token : ${_userLoading ? '' : tokens}',
          267,
          93,
          88,
          14,
          10,
          color: Colors.white,
          weight: FontWeight.w600,
        ),
        _asset('line9', 51, 140.5, 293, 1),
        if (_userLoading)
          helavioAt(38, 81, 324, 53, const HelavioHomeSkeleton(balance: true)),
        _text(
          'Informasi rekening',
          51,
          149,
          200,
          14,
          10,
          color: Colors.white,
          weight: FontWeight.w600,
        ),
        _asset('vector3', 337.5, 151.5, 7.00003, 10.0001),
        _tap(
          'Informasi rekening',
          38,
          141,
          324,
          39,
          () => showHelavioUnavailable(context, 'Informasi rekening'),
        ),
        for (final item in [
          (0, 56.0, 'Panduan'),
          (1, 139.0, 'Keluhan'),
          (2, 222.0, 'Pesan'),
          (3, 305.0, 'Langganan'),
        ]) ...[
          helavioAt(
            item.$2,
            195,
            40,
            40,
            HelavioFeatureIcon(
              key: ValueKey('helavio-feature-icon-${item.$1}'),
              index: item.$1,
            ),
          ),
          helavioAt(
            item.$2 - 12,
            243,
            64,
            13,
            Center(child: helavioText(item.$3, 9)),
          ),
          _tap(item.$3, item.$2 - 12, 190, 64, 72, () => _quickAction(item.$1)),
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
          const Color(0x57178072),
          45,
          border: Border.all(color: helavioTeal),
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
          () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) =>
                  AturFiturScreen(onNotifications: widget.onNotifications),
            ),
          ),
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
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: _image(0),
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
              for (var i = 0; i < (_doctors.isNotEmpty ? _doctors.length : 4); i++)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _doctor(i),
                ),
            ],
          ),
        ),
      ),
      _text(
        _doctors.isNotEmpty
            ? 'Dokter terverifikasi • sinkron dengan website Helavio'
            : 'Masuk untuk memuat dokter terverifikasi Helavio',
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
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: _image(index),
              ),
            ),
          ),
          _asset('rectangle84', 0, 81, 132, 51),
          helavioAt(6, 86, 121, 42, helavioText(_title(index), 8, lines: 4)),
        ],
      ),
    ),
  );

  Widget _doctor(int index) {
    final DoctorOption? realDoctor =
        index < _doctors.length ? _doctors[index] : null;
    final name =
        realDoctor?.name ??
        ['dr. Ironi', 'dr. Dokter', 'dr. Rusdi', 'dr. Rusdi'][index % 4];
    final specialty = realDoctor?.specialty ?? 'Dokter umum';
    final badge = realDoctor != null ? 'Terverifikasi' : 'Contoh profil';
    return SizedBox(
      width: 134,
      height: 184,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 10.4,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
          ),
          helavioAt(
            5,
            7,
            124,
            97,
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                helavioAsset(
                  [
                    'rectangle91',
                    'rectangle92',
                    'rectangle93',
                    'rectangle93',
                  ][index % 4],
                  'png',
                ),
                fit: BoxFit.cover,
              ),
            ),
          ),
          _text(name, 8, 110, 80, 12, 10, weight: FontWeight.w700),
          _text(
            specialty,
            8,
            123,
            100,
            8,
            5,
            color: const Color(0xFF848484),
          ),
          _text(badge, 87, 113, 42, 8, 5),
          _asset('ellipse41', 8, 154, 21, 21),
          _asset('ellipse41', 35, 154, 21, 21),
          _asset('ant_design_star_filled', 10, 156, 17, 17),
          _asset('mdi_book_edit', 38, 157, 15, 15),
          _box(
            70,
            154,
            57,
            21,
            const Color(0x57178072),
            45,
            border: Border.all(color: helavioTeal),
          ),
          _asset('bi_chat_dots_fill', 77, 159, 10, 10),
          _text(
            'Chat',
            95,
            159,
            28,
            12,
            9,
            color: const Color(0xFF0F6055),
            weight: FontWeight.w700,
          ),
          _tap(
            'Profil $name',
            0,
            0,
            134,
            146,
            () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) =>
                    PesanMasukScreen(preselectedDoctorId: realDoctor?.id),
              ),
            ),
          ),
          _tap(
            'Ulasan $name',
            0,
            148,
            32,
            36,
            () => showHelavioUnavailable(context, 'Ulasan dokter'),
          ),
          _tap(
            'Janji $name',
            32,
            148,
            32,
            36,
            () => showHelavioUnavailable(context, 'Janji konsultasi'),
          ),
          _tap(
            'Chat $name',
            67,
            148,
            67,
            36,
            () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) =>
                    PesanMasukScreen(preselectedDoctorId: realDoctor?.id),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }
}
