import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/helavio_theme.dart';
import '../widgets/helavio_shared_transition.dart';
import 'profile_screen.dart';

/// Figma 2142:901 (Informasi Akun).
class AccountInfoScreen extends StatelessWidget {
  const AccountInfoScreen({super.key, this.avatarHeroTag});

  final String? avatarHeroTag;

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

  Widget _buildAvatar(String? avatarPath, String? avatarUrl, String name) {
    ImageProvider? image;
    if (avatarPath != null &&
        avatarPath.isNotEmpty &&
        File(avatarPath).existsSync()) {
      image = FileImage(File(avatarPath));
    } else if (avatarUrl != null && avatarUrl.isNotEmpty) {
      image = NetworkImage(avatarUrl);
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        HelavioHero(
          tag: avatarHeroTag,
          child: CircleAvatar(
            radius: 42,
            backgroundColor: HelavioColors.softTintAlt,
            backgroundImage: image,
            child: image == null
                ? Text(
                    _initials(name),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: HelavioColors.tealDark,
                    ),
                  )
                : null,
          ),
        ),
        Positioned(
          right: -2,
          bottom: 0,
          child: Container(
            width: 26,
            height: 26,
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
              Icons.camera_alt_outlined,
              size: 13,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  void _openEdit(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          startEditing: true,
          avatarHeroTag: avatarHeroTag,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final name = user?['name']?.toString() ?? 'Pengguna Helavio';
    final email = user?['email']?.toString() ?? 'Belum ada email';
    final phone = user?['phone']?.toString() ?? '-';
    final ageRaw = user?['age']?.toString();
    final age = (ageRaw != null && ageRaw.isNotEmpty) ? '$ageRaw Tahun' : '-';
    final role = switch ('${user?['role'] ?? 'pengguna'}') {
      'admin' => 'Admin',
      'dokter' || 'doctor' => 'Dokter Terverifikasi',
      _ => auth.isPremium ? 'Pasien · Helavio Premium' : 'Pasien · Akun Aktif',
    };
    final avatarUrl =
        user?['avatar']?.toString() ?? user?['photo']?.toString();

    return Scaffold(
      backgroundColor: HelavioColors.canvas,
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: HelavioColors.headerGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 14),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Informasi Akun',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _openEdit(context),
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
              children: [
                Center(child: _buildAvatar(auth.avatarPath, avatarUrl, name)),
                const SizedBox(height: 12),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: HelavioColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  email,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: HelavioColors.muted,
                  ),
                ),
                const SizedBox(height: 22),
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'Data Pribadi',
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
                      _InfoRow(
                        icon: Icons.person_outline_rounded,
                        label: 'Nama Lengkap',
                        value: name,
                      ),
                      const Divider(
                        height: 1,
                        indent: 58,
                        endIndent: 16,
                        color: HelavioColors.divider,
                      ),
                      _InfoRow(
                        icon: Icons.email_outlined,
                        label: 'Alamat Email',
                        value: email,
                        pillText: 'Terverifikasi',
                        pillBg: HelavioColors.successSoft,
                        pillFg: HelavioColors.successInk,
                      ),
                      const Divider(
                        height: 1,
                        indent: 58,
                        endIndent: 16,
                        color: HelavioColors.divider,
                      ),
                      _InfoRow(
                        icon: Icons.phone_outlined,
                        label: 'Nomor Telepon',
                        value: phone,
                      ),
                      const Divider(
                        height: 1,
                        indent: 58,
                        endIndent: 16,
                        color: HelavioColors.divider,
                      ),
                      _InfoRow(
                        icon: Icons.cake_outlined,
                        label: 'Usia',
                        value: age,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'Status & Keamanan',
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
                      _InfoRow(
                        icon: Icons.verified_user_outlined,
                        label: 'Peran Akun',
                        value: role,
                      ),
                      const Divider(
                        height: 1,
                        indent: 58,
                        endIndent: 16,
                        color: HelavioColors.divider,
                      ),
                      _InfoRow(
                        icon: Icons.lock_outline_rounded,
                        label: 'Kata Sandi & Keamanan',
                        value: 'Terlindungi enkripsi Helavio',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: () => _openEdit(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: HelavioColors.tealDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text(
                      'Edit Profil',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.pillText,
    this.pillBg,
    this.pillFg,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? pillText;
  final Color? pillBg;
  final Color? pillFg;

  @override
  Widget build(BuildContext context) {
    return Padding(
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
                  label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: HelavioColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: HelavioColors.ink,
                  ),
                ),
              ],
            ),
          ),
          if (pillText != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: pillBg ?? HelavioColors.softTint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                pillText!,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: pillFg ?? HelavioColors.tealDark,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
