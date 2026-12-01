import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/helavio_ui.dart';
import '../widgets/helavio_customer_service.dart';
import '../widgets/helavio_press_highlight.dart';
import 'account_info_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';

/// Account frame 2058:1237. Navigation is supplied by the shared main scaffold.
class AccountScreen extends StatelessWidget {
  final VoidCallback onNotifications;
  const AccountScreen({super.key, required this.onNotifications});

  void _edit(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => const ProfileScreen(startEditing: true),
    ),
  );

  Future<void> _logout(
    BuildContext context, {
    bool switchAccount = false,
  }) async {
    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          switchAccount ? 'Masuk dengan akun lain?' : 'Keluar dari Helavio?',
        ),
        content: Text(
          switchAccount
              ? 'Kamu akan keluar dari akun ini untuk masuk dengan akun lain.'
              : 'Kamu bisa masuk kembali kapan saja.',
        ),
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
    if (confirmed != true || !context.mounted) return;
    navigator.popUntil((route) => route.isFirst);
    await auth.logout();
  }

  void _options(BuildContext context, {bool account = false}) {
    final user = context.read<AuthProvider>().user;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                account ? 'Akun aktif' : 'Pengaturan akun',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                ),
              ),
              if (account)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('${user?['email'] ?? 'Belum ada email'}'),
                ),
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: helavioTeal),
                title: const Text('Edit profil'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _edit(context);
                },
              ),
              if (!account)
                ListTile(
                  leading: const Icon(Icons.history, color: helavioTeal),
                  title: const Text('Riwayat konsultasi'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const HistoryScreen(),
                      ),
                    );
                  },
                ),
              ListTile(
                leading: const Icon(Icons.logout, color: helavioTeal),
                title: Text(account ? 'Masuk dengan akun lain' : 'Keluar akun'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _logout(context, switchAccount: account);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _language(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (context) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Bahasa aplikasi',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
            ),
            ListTile(
              title: const Text('Indonesia'),
              trailing: const Icon(Icons.check, color: helavioTeal),
              onTap: () => Navigator.pop(context),
            ),
            const Text('Helavio saat ini tersedia dalam bahasa Indonesia.'),
          ],
        ),
      ),
    ),
  );

  void _updates(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Informasi pembaruan'),
      content: const Text(
        'Helavio 1.0.0\n\nTampilan beranda dan akun baru, '
        'notifikasi, loading artikel, serta akses kontak admin.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );

  void _comingSoon(BuildContext context, String title) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: const Text(
        'Fitur ini sedang disiapkan. Kamu bisa menghubungi admin melalui menu Masukan.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Mengerti'),
        ),
      ],
    ),
  );

  Widget _avatar(AuthProvider auth) {
    final fallback = ColoredBox(
      color: const Color(0xFFE1F2EE),
      child: Center(
        child: Text(
          _initials('${auth.user?['name'] ?? 'Pengguna'}'),
          style: const TextStyle(
            fontSize: 52,
            fontWeight: FontWeight.w700,
            color: helavioTeal,
          ),
        ),
      ),
    );
    final path = auth.avatarPath;
    final url = auth.user?['avatar'] ?? auth.user?['photo'];
    Widget image = fallback;
    if (path != null &&
        path.isNotEmpty &&
        !path.startsWith('http') &&
        File(path).existsSync()) {
      image = Image.file(
        File(path),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    } else {
      final address = (path?.startsWith('http') ?? false)
          ? path!
          : '${url ?? ''}';
      if (address.isNotEmpty) {
        image = Image.network(
          address,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        );
      }
    }
    return ClipOval(child: image);
  }

  String _initials(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2);
    return words.isEmpty
        ? 'H'
        : words.map((s) => s.substring(0, 1).toUpperCase()).join();
  }

  Widget _svg(String name, double x, double y, double w, double h) =>
      helavioAt(x, y, w, h, helavioSvg('account_$name'));

  Widget _tap(
    String label,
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
      label: label,
      child: InkWell(
        key: ValueKey('account-$label'),
        onTap: action,
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  );

  Widget _content(BuildContext context, AuthProvider auth) {
    final user = auth.user;
    final role = switch ('${user?['role'] ?? 'user'}') {
      'admin' => 'Admin',
      'doctor' => 'Dokter',
      _ => 'Pengguna',
    };
    final items = [
      (
        'Langganan',
        'Eksplor semua manfaat berlangganan premium',
        335.0,
        0.0,
        () => _comingSoon(context, 'Langganan'),
      ),
      (
        'Notifikasi',
        'Pesan, transaksi dan update terkini',
        395.0,
        0.0,
        onNotifications,
      ),
      (
        'Informasi akun',
        'Alamat email, usia, nomor telepon dan lain lain',
        455.0,
        0.0,
        () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const AccountInfoScreen()),
        ),
      ),
      (
        'Bahasa aplikasi',
        'Indonesia (bahasa sistem)',
        515.0,
        0.0,
        () => _language(context),
      ),
      (
        'Pesan',
        'Pesan masuk dan pesan keluar',
        575.0,
        1.0,
        () => _comingSoon(context, 'Pesan'),
      ),
      (
        'Informasi pembaruan',
        'Versi aplikasi dan fitur terbaru',
        635.0,
        2.0,
        () => _updates(context),
      ),
      (
        'Masukan',
        'Timbal balik, kontak admin, dan laporan bug',
        693.0,
        2.0,
        () => showHelavioCustomerService(context),
      ),
    ];
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        _svg('add', 19, 15, 30, 30),
        helavioAt(
          352,
          15,
          30,
          30,
          Transform.rotate(
            angle: math.pi / 2,
            child: helavioSvg('account_menu'),
          ),
        ),
        helavioAt(
          62,
          8,
          270,
          44,
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    '${user?['email'] ?? 'Belum ada email'}',
                    key: const ValueKey('account-email'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 16,
                  height: 16,
                  child: helavioSvg('account_arrow_down'),
                ),
              ],
            ),
          ),
        ),
        _tap(
          'Tambah akun',
          12,
          8,
          44,
          44,
          () => _options(context, account: true),
        ),
        _tap(
          'Akun aktif',
          62,
          8,
          270,
          44,
          () => _options(context, account: true),
        ),
        _tap('Pengaturan', 345, 8, 44, 44, () => _options(context)),
        helavioAt(115, 99, 164, 164, _avatar(auth)),
        _svg('edit_circle', 231, 234, 29, 29),
        _svg('pencil', 238, 241, 16, 16),
        _tap('Edit profil', 224, 227, 44, 44, () => _edit(context)),
        helavioAt(
          22.5,
          271,
          350,
          24,
          Center(
            child: helavioText(
              '${user?['name'] ?? 'Pengguna Helavio'}',
              20,
              weight: FontWeight.w700,
              lines: 1,
            ),
          ),
        ),
        helavioAt(
          22.5,
          295,
          350,
          12,
          Center(child: helavioText(role, 10, color: const Color(0xFF6C6C6C))),
        ),
        _svg('premium', 20, 336, 32, 32),
        _svg('bell', 25.7075, 399.583, 19.5851, 25.5104),
        _svg('info', 26, 459.5, 20, 25),
        // The composite Figma exports are empty; the visible leaf vectors
        // retain their exact root dimensions and offsets from design context.
        _svg('language', 22.9167, 519.5, 25.8333, 24.25),
        _svg('lang_mark', 29.3333, 530.75, 1.66667, 2.58333),
        _svg('messages', 27.625, 580.667, 22.75, 21.875),
        _svg('update', 30, 639, 16, 26),
        _svg('help', 24.8125, 696.8125, 25.375, 25.375),
        for (final item in items) ...[
          helavioAt(
            70 + item.$4,
            item.$3,
            300,
            18,
            helavioText(item.$1, 14, color: const Color(0xFF0F6055), lines: 1),
          ),
          helavioAt(
            71 + item.$4,
            item.$3 + 19,
            304,
            14,
            helavioText(item.$2, 11, color: const Color(0xFF676767), lines: 1),
          ),
          helavioAt(
            0,
            item.$3 - 12,
            393,
            60,
            HelavioPressHighlight(
              key: ValueKey('account-${item.$1}'),
              label: item.$1,
              onTap: item.$5,
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: ColoredBox(
        color: Colors.white,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = constraints.maxWidth / 393;
            final top = MediaQuery.paddingOf(context).top;
            return SingleChildScrollView(
              key: const ValueKey('account-scroll'),
              child: Stack(
                children: [
                  Positioned(
                    top: -126 * scale,
                    left: -66 * scale,
                    width: 499 * scale,
                    height: 308 * scale + top,
                    child: DecoratedBox(
                      key: const ValueKey('account-header-gradient'),
                      decoration: BoxDecoration(
                        gradient: _headerGradient(
                          499 * scale,
                          308 * scale + top,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: top),
                    child: SizedBox(
                      width: constraints.maxWidth,
                      height: 760 * scale,
                      child: FittedBox(
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: 393,
                          height: 760,
                          child: _content(context, auth),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  LinearGradient _headerGradient(double width, double height) {
    // Figma CSS: 241.0926deg, teal at 43.435%, mint at 103.64%.
    // One gradient line follows the full rectangle, including the status bar.
    final angle = 234.96427562852767 * math.pi / 180;
    final dx = math.sin(angle);
    final dy = -math.cos(angle);
    final length = width * dx.abs() + height * dy.abs();
    const teal = Color(0xFF3DAD9E); // rgba(0,147,127,.76) over white.
    const mint = Color(0xFF00D0B4);
    final edge = Color.lerp(teal, mint, (1 - .43435) / (1.0364 - .43435))!;
    return LinearGradient(
      begin: Alignment(-dx * length / width, -dy * length / height),
      end: Alignment(dx * length / width, dy * length / height),
      colors: [teal, teal, edge],
      stops: const [0, .43435, 1],
    );
  }
}
