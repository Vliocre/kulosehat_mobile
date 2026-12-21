import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../services/helavio_realtime_service.dart';
import '../theme/helavio_theme.dart';
import '../widgets/helavio_customer_service.dart';
import '../widgets/helavio_shared_transition.dart';
import 'account_info_screen.dart';
import 'history_screen.dart';
import 'pesan_masuk_screen.dart';
import 'premium_plans_screen.dart';
import 'profile_screen.dart';

/// Halaman Profil Helavio dengan badge pesan belum dibaca realtime.
class AccountScreen extends StatefulWidget {
  final VoidCallback onNotifications;
  final int unreadNotifications;
  final ApiService? api;
  final bool enableRealtime;

  const AccountScreen({
    super.key,
    required this.onNotifications,
    this.unreadNotifications = 0,
    this.api,
    this.enableRealtime = true,
  });

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late final ApiService _api;
  HelavioRealtimeService? _realtime;
  StreamSubscription<RealtimeMessageEvent>? _msgSub;
  StreamSubscription<RealtimeConversationEvent>? _convSub;

  String _lastBmi = '22.5 (Normal)';
  int _unreadMessagesCount = 0;
  int? _currentUserId;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ApiService();
    _loadLastBmi();
    _loadUnreadCount();
    if (widget.enableRealtime) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _connectInboxRealtime();
      });
    }
  }

  @override
  void dispose() {
    _msgSub?.cancel();
    _convSub?.cancel();
    if (_realtime != null) {
      unawaited(_realtime!.dispose());
    }
    super.dispose();
  }

  Future<void> _loadUnreadCount() async {
    try {
      final count = await _api.getUnreadMessagesCount();
      if (mounted && count != _unreadMessagesCount) {
        setState(() => _unreadMessagesCount = count < 0 ? 0 : count);
      }
    } catch (_) {}
  }

  Future<void> _connectInboxRealtime() async {
    int? userId;
    try {
      final raw = context.read<AuthProvider>().user?['id'];
      if (raw is int) {
        userId = raw;
      } else if (raw is num) {
        userId = raw.toInt();
      } else {
        userId = int.tryParse(raw?.toString() ?? '');
      }
    } catch (_) {}
    userId ??= await _api.getCurrentUserId();
    if (!mounted || userId == null || userId <= 0) return;

    _currentUserId = userId;
    final realtime = HelavioRealtimeService(api: _api);
    _realtime = realtime;

    _msgSub = realtime.messages.listen((event) {
      if (!mounted || _currentUserId == null) return;
      if (event.recipientId == _currentUserId) {
        setState(() {
          _unreadMessagesCount =
              event.recipientUnreadCount < 0 ? 0 : event.recipientUnreadCount;
        });
      }
    });

    _convSub = realtime.conversationUpdates.listen((event) {
      if (!mounted || _currentUserId == null) return;
      final next = event.unreadCountForUser(_currentUserId!);
      setState(() => _unreadMessagesCount = next < 0 ? 0 : next);
    });

    unawaited(realtime.connect(['private-user.$userId.inbox']));
  }

  Future<void> _loadLastBmi() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('helavio_last_bmi');
      if (saved != null && saved.isNotEmpty && mounted) {
        setState(() => _lastBmi = saved);
      }
    } catch (_) {}
  }

  void _edit(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => const ProfileScreen(
        startEditing: true,
        avatarHeroTag: 'helavio-user-avatar',
      ),
    ),
  );

  Future<void> _logout(
    BuildContext context, {
    bool switchAccount = false,
  }) async {
    final auth = context.read<AuthProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          switchAccount ? 'Ganti akun Helavio?' : 'Keluar dari Helavio?',
        ),
        content: Text(
          switchAccount
              ? 'Sesi akun aktif akan ditutup agar Anda bisa masuk dengan akun lain.'
              : 'Anda perlu masuk kembali untuk membuka data akun Anda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(switchAccount ? 'Ganti akun' : 'Keluar'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) await auth.logout();
  }

  void _options(BuildContext context, {bool account = false}) {
    final auth = context.read<AuthProvider>();
    final user = auth.user;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD0DDD9),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                account ? 'Akun Aktif' : 'Pengaturan Akun',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: HelavioColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${user?['email'] ?? 'Belum ada email'}',
                style: const TextStyle(
                  fontSize: 13,
                  color: HelavioColors.muted,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.edit_outlined,
                  color: HelavioColors.tealDark,
                ),
                title: const Text('Edit profil'),
                onTap: () {
                  Navigator.pop(sheet);
                  _edit(context);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.switch_account_outlined,
                  color: HelavioColors.tealDark,
                ),
                title: const Text('Tambah atau ganti akun'),
                onTap: () {
                  Navigator.pop(sheet);
                  _logout(context, switchAccount: true);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.logout_rounded,
                  color: HelavioColors.danger,
                ),
                title: const Text(
                  'Keluar',
                  style: TextStyle(color: HelavioColors.danger),
                ),
                onTap: () {
                  Navigator.pop(sheet);
                  _logout(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _language(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Bahasa Aplikasi'),
      content: const Text(
        'Helavio saat ini menggunakan Bahasa Indonesia mengikuti sistem perangkat.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Mengerti'),
        ),
      ],
    ),
  );

  void _updates(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Informasi Pembaruan'),
      content: const Text(
        'Versi aplikasi 1.0.0.\nPembaruan terkini mencakup floating navbar, Faskes Terdekat, Pesan Masuk, Chat Dokter, CAPTCHA Turnstile, dan Langganan Premium Midtrans.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'H';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Widget _buildAvatar(AuthProvider auth, String name) {
    final path = auth.avatarPath;
    final url =
        auth.user?['avatar']?.toString() ?? auth.user?['photo']?.toString();
    ImageProvider? image;
    if (path != null && path.isNotEmpty) {
      if (path.startsWith('http://') || path.startsWith('https://')) {
        image = NetworkImage(path);
      } else if (File(path).existsSync()) {
        image = FileImage(File(path));
      }
    } else if (url != null && url.isNotEmpty) {
      image = NetworkImage(url);
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        HelavioHero(
          tag: 'helavio-user-avatar',
          child: CircleAvatar(
            radius: 30,
            backgroundColor: HelavioColors.softTintAlt,
            backgroundImage: image,
            child: image == null
                ? Text(
                    _initials(name),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: HelavioColors.tealDark,
                    ),
                  )
                : null,
          ),
        ),
        Positioned(
          right: -2,
          bottom: -2,
          child: GestureDetector(
            onTap: () => _edit(context),
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: HelavioColors.tealDark,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.edit_rounded,
                size: 12,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final name = '${user?['name'] ?? 'Pengguna Helavio'}';
    final email = '${user?['email'] ?? 'Belum ada email'}';
    final age = user?['age'] != null ? '${user?['age']} thn' : null;
    final role = switch ('${user?['role'] ?? 'pengguna'}') {
      'admin' => 'Admin',
      'dokter' || 'doctor' => 'Dokter',
      _ => 'Pengguna',
    };

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: HelavioColors.canvas,
        body: ListView(
          padding: const EdgeInsets.only(bottom: 104),
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: HelavioColors.headerGradient,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 46),
                  child: Row(
                    children: [
                      IconButton(
                        key: const ValueKey('account-Tambah akun'),
                        onPressed: () => _options(context, account: true),
                        icon: const Icon(
                          Icons.add_rounded,
                          color: Colors.white,
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: InkWell(
                            key: const ValueKey('account-Akun aktif'),
                            onTap: () => _options(context, account: true),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      email,
                                      key: const ValueKey('account-email'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('account-Pengaturan'),
                        onPressed: () => _options(context),
                        icon: const Icon(
                          Icons.menu_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -30),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: HelavioColors.cardShadow,
                      ),
                      child: Row(
                        children: [
                          _buildAvatar(auth, name),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: HelavioColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: HelavioColors.softTint,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        role,
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: HelavioColors.tealDark,
                                        ),
                                      ),
                                    ),
                                    if (age != null)
                                      Text(
                                        '· $age',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: HelavioColors.muted,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'BMI terakhir: $_lastBmi',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: HelavioColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            key: const ValueKey('account-Edit profil'),
                            onPressed: () => _edit(context),
                            style: FilledButton.styleFrom(
                              backgroundColor: HelavioColors.softTint,
                              foregroundColor: HelavioColors.tealDark,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              minimumSize: Size.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            child: const Text(
                              'Edit Profil',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      key: const ValueKey('account-Langganan'),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const PremiumPlansScreen(),
                        ),
                      ),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFFFF8E1), Color(0xFFFEF0C7)],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF92400E)
                                  .withValues(alpha: 0.08),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFDE68A),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.workspace_premium_rounded,
                                color: Color(0xFF92400E),
                                size: 21,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    auth.isPremium
                                        ? 'Helavio Plus Aktif'
                                        : 'Helavio Plus',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: HelavioColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Konsultasi prioritas & analisis AI tanpa batas',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF78511A),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: Color(0xFF92400E),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        'Akun & Aktivitas',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: HelavioColors.muted,
                        ),
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: HelavioColors.cardShadow,
                      ),
                      child: Column(
                        children: [
                          _AccountMenuRow(
                            key: const ValueKey('account-Informasi akun'),
                            icon: Icons.person_outline_rounded,
                            title: 'Informasi Akun',
                            subtitle:
                                'Email, usia, nomor telepon, dan data diri',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => const AccountInfoScreen(
                                  avatarHeroTag: 'helavio-user-avatar',
                                ),
                              ),
                            ),
                          ),
                          const Divider(
                            height: 1,
                            indent: 58,
                            endIndent: 16,
                            color: HelavioColors.divider,
                          ),
                          _AccountMenuRow(
                            key: const ValueKey('account-Pesan'),
                            icon: Icons.chat_bubble_outline_rounded,
                            title: 'Pesan Masuk',
                            subtitle: _unreadMessagesCount > 0
                                ? '$_unreadMessagesCount pesan belum dibaca dari dokter'
                                : 'Balasan dokter dan ruang konsultasi',
                            badgeCount: _unreadMessagesCount,
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => PesanMasukScreen(api: _api),
                                ),
                              );
                              if (mounted) {
                                _loadUnreadCount();
                              }
                            },
                          ),
                          const Divider(
                            height: 1,
                            indent: 58,
                            endIndent: 16,
                            color: HelavioColors.divider,
                          ),
                          _AccountMenuRow(
                            key: const ValueKey('account-Notifikasi'),
                            icon: Icons.notifications_none_rounded,
                            title: 'Notifikasi',
                            subtitle: 'Pengaturan pengingat & update terkini',
                            badgeCount: widget.unreadNotifications,
                            onTap: widget.onNotifications,
                          ),
                          const Divider(
                            height: 1,
                            indent: 58,
                            endIndent: 16,
                            color: HelavioColors.divider,
                          ),
                          _AccountMenuRow(
                            icon: Icons.history_rounded,
                            title: 'Riwayat Konsultasi',
                            subtitle: 'Catatan keluhan dan tanggapan dokter',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => const HistoryScreen(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        'Preferensi & Bantuan',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: HelavioColors.muted,
                        ),
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: HelavioColors.cardShadow,
                      ),
                      child: Column(
                        children: [
                          _AccountMenuRow(
                            icon: Icons.language_rounded,
                            title: 'Bahasa Aplikasi',
                            trailingText: 'Indonesia',
                            onTap: () => _language(context),
                          ),
                          const Divider(
                            height: 1,
                            indent: 58,
                            endIndent: 16,
                            color: HelavioColors.divider,
                          ),
                          _AccountMenuRow(
                            icon: Icons.system_update_alt_rounded,
                            title: 'Informasi Pembaruan',
                            trailingPill: 'v1.0.0',
                            onTap: () => _updates(context),
                          ),
                          const Divider(
                            height: 1,
                            indent: 58,
                            endIndent: 16,
                            color: HelavioColors.divider,
                          ),
                          _AccountMenuRow(
                            key: const ValueKey('account-Masukan'),
                            icon: Icons.help_outline_rounded,
                            title: 'Masukan & Bantuan',
                            onTap: () => showHelavioCustomerService(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      onTap: () => _logout(context),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEFEF),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.logout_rounded,
                              size: 18,
                              color: HelavioColors.dangerInk,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Keluar Akun',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: HelavioColors.dangerInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountMenuRow extends StatelessWidget {
  const _AccountMenuRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.badgeCount = 0,
    this.trailingText,
    this.trailingPill,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final int badgeCount;
  final String? trailingText;
  final String? trailingPill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: HelavioColors.softTint,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 19, color: HelavioColors.tealDark),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: HelavioColors.ink,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: HelavioColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (badgeCount > 0)
              Container(
                key: const ValueKey('account-unread-badge'),
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: HelavioColors.danger,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeCount > 99 ? '99+' : '$badgeCount',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            if (trailingText != null)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  trailingText!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: HelavioColors.muted,
                  ),
                ),
              ),
            if (trailingPill != null)
              Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: HelavioColors.softTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  trailingPill!,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: HelavioColors.tealDark,
                  ),
                ),
              ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 19,
              color: HelavioColors.subtle,
            ),
          ],
        ),
      ),
    );
  }
}
