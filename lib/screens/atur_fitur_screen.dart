import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/helavio_theme.dart';
import '../widgets/helavio_customer_service.dart';
import 'alice_ai_screen.dart';
import 'bmi_calculator_screen.dart';
import 'category_screen.dart';
import 'explore_screen.dart';
import 'faskes_terdekat_screen.dart';
import 'history_screen.dart';
import 'keluhan_screen.dart';
import 'pesan_masuk_screen.dart';
import 'premium_plans_screen.dart';

class HelavioFeatureItem {
  const HelavioFeatureItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.tint,
    required this.iconColor,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color tint;
  final Color iconColor;
}

/// Figma 2140:386 (Atur Fitur) & 2140:533 (Atur Fitur - Mode Edit).
class AturFiturScreen extends StatefulWidget {
  const AturFiturScreen({super.key, this.onNotifications});

  final VoidCallback? onNotifications;

  static const String prefsKey = 'helavio_favorite_features';
  static const List<String> defaultFavorites = [
    'panduan',
    'keluhan',
    'pesan',
    'langganan',
  ];

  static const List<HelavioFeatureItem> allFeatures = [
    HelavioFeatureItem(
      id: 'alice',
      label: 'Alice AI',
      icon: Icons.smart_toy_outlined,
      tint: Color(0xFFE6F6F2),
      iconColor: HelavioColors.tealDark,
    ),
    HelavioFeatureItem(
      id: 'bmi',
      label: 'Kalkulator BMI',
      icon: Icons.monitor_weight_outlined,
      tint: Color(0xFFEBF4FF),
      iconColor: Color(0xFF1D4ED8),
    ),
    HelavioFeatureItem(
      id: 'topik',
      label: 'Topik Penyakit',
      icon: Icons.monitor_heart_outlined,
      tint: Color(0xFFFEECEC),
      iconColor: Color(0xFFB91C1C),
    ),
    HelavioFeatureItem(
      id: 'artikel',
      label: 'Artikel Sehat',
      icon: Icons.article_outlined,
      tint: Color(0xFFEBF4FF),
      iconColor: Color(0xFF2563EB),
    ),
    HelavioFeatureItem(
      id: 'keluhan',
      label: 'Keluhan',
      icon: Icons.medical_services_outlined,
      tint: Color(0xFFE6F6F2),
      iconColor: HelavioColors.tealDark,
    ),
    HelavioFeatureItem(
      id: 'riwayat',
      label: 'Riwayat',
      icon: Icons.history_rounded,
      tint: Color(0xFFE8F5F1),
      iconColor: HelavioColors.teal,
    ),
    HelavioFeatureItem(
      id: 'faskes',
      label: 'Faskes Terdekat',
      icon: Icons.location_on_outlined,
      tint: Color(0xFFE6F6F2),
      iconColor: HelavioColors.tealDark,
    ),
    HelavioFeatureItem(
      id: 'pesan',
      label: 'Pesan',
      icon: Icons.chat_bubble_outline_rounded,
      tint: Color(0xFFE6F6F2),
      iconColor: HelavioColors.teal,
    ),
    HelavioFeatureItem(
      id: 'panduan',
      label: 'Panduan',
      icon: Icons.menu_book_outlined,
      tint: Color(0xFFEBF4FF),
      iconColor: Color(0xFF0284C7),
    ),
    HelavioFeatureItem(
      id: 'notifikasi',
      label: 'Notifikasi',
      icon: Icons.notifications_none_rounded,
      tint: Color(0xFFFFF4E5),
      iconColor: Color(0xFFD97706),
    ),
    HelavioFeatureItem(
      id: 'langganan',
      label: 'Langganan',
      icon: Icons.workspace_premium_outlined,
      tint: Color(0xFFFFF7E6),
      iconColor: Color(0xFFD97706),
    ),
    HelavioFeatureItem(
      id: 'bantuan',
      label: 'Bantuan Admin',
      icon: Icons.support_agent_rounded,
      tint: Color(0xFFEEF2FF),
      iconColor: Color(0xFF4F46E5),
    ),
  ];

  static HelavioFeatureItem byId(String id) {
    for (final item in allFeatures) {
      if (item.id == id) return item;
    }
    return allFeatures.first;
  }

  static Future<List<String>> loadFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(prefsKey);
      if (saved != null && saved.length == 4) return saved;
    } catch (_) {}
    return List<String>.from(defaultFavorites);
  }

  @override
  State<AturFiturScreen> createState() => _AturFiturScreenState();
}

class _AturFiturScreenState extends State<AturFiturScreen> {
  List<String> _favorites = List<String>.from(AturFiturScreen.defaultFavorites);
  bool _editMode = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await AturFiturScreen.loadFavorites();
    if (!mounted) return;
    setState(() => _favorites = loaded);
  }

  Future<void> _save() async {
    if (_favorites.length != 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih tepat 4 fitur favorit.')),
      );
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(AturFiturScreen.prefsKey, _favorites);
    if (!mounted) return;
    setState(() => _editMode = false);
    Navigator.of(context).pop(_favorites);
  }

  void _toggleFeature(String id) {
    setState(() {
      if (_favorites.contains(id)) {
        _favorites.remove(id);
      } else if (_favorites.length < 4) {
        _favorites.add(id);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Maksimal 4 fitur favorit. Hapus satu terlebih dulu.'),
          ),
        );
      }
    });
  }

  void _openFeature(String id) {
    switch (id) {
      case 'alice':
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const AliceAiScreen()),
        );
      case 'bmi':
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const BmiCalculatorScreen()),
        );
      case 'topik':
      case 'panduan':
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const CategoryScreen()),
        );
      case 'artikel':
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const ExploreScreen()),
        );
      case 'keluhan':
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const KeluhanScreen()),
        );
      case 'riwayat':
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const HistoryScreen()),
        );
      case 'faskes':
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const FaskesTerdekatScreen()),
        );
      case 'pesan':
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const PesanMasukScreen()),
        );
      case 'langganan':
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const PremiumPlansScreen()),
        );
      case 'notifikasi':
        if (widget.onNotifications != null) {
          Navigator.pop(context);
          widget.onNotifications!();
        }
      case 'bantuan':
        showHelavioCustomerService(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HelavioColors.canvas,
      appBar: AppBar(
        backgroundColor: HelavioColors.tealDark,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            _editMode ? Icons.close_rounded : Icons.arrow_back_ios_new_rounded,
            size: 19,
          ),
          onPressed: () {
            if (_editMode) {
              setState(() => _editMode = false);
              _load();
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
        title: Text(
          _editMode ? 'Ubah Fitur Favorit' : 'Atur Fitur',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        actions: [
          if (_editMode)
            TextButton(
              onPressed: () => setState(
                () => _favorites = List<String>.from(
                  AturFiturScreen.defaultFavorites,
                ),
              ),
              child: const Text(
                'Reset',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Fitur Favorit',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: HelavioColors.ink,
                        ),
                      ),
                    ),
                    if (_editMode)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: HelavioColors.softTint,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${_favorites.length} / 4 terpilih',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: HelavioColors.tealDark,
                          ),
                        ),
                      )
                    else
                      TextButton.icon(
                        onPressed: () => setState(() => _editMode = true),
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        label: const Text('Atur'),
                        style: TextButton.styleFrom(
                          foregroundColor: HelavioColors.tealDark,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: HelavioColors.cardShadow,
                  ),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _favorites.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 0.85,
                        ),
                    itemBuilder: (context, i) {
                      final item = AturFiturScreen.byId(_favorites[i]);
                      return _FeatureTile(
                        item: item,
                        badge: _editMode ? _TileBadge.remove : _TileBadge.none,
                        onTap: () => _editMode
                            ? _toggleFeature(item.id)
                            : _openFeature(item.id),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _editMode ? 'Semua Fitur' : 'Fitur Utama',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: HelavioColors.ink,
                        ),
                      ),
                    ),
                    Text(
                      _editMode ? 'Ketuk untuk tambah' : 'Pilih fitur',
                      style: const TextStyle(
                        fontSize: 12,
                        color: HelavioColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: HelavioColors.cardShadow,
                  ),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: AturFiturScreen.allFeatures.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 8,
                          childAspectRatio: 0.78,
                        ),
                    itemBuilder: (context, i) {
                      final item = AturFiturScreen.allFeatures[i];
                      final isFav = _favorites.contains(item.id);
                      return _FeatureTile(
                        item: item,
                        badge: !_editMode
                            ? _TileBadge.none
                            : (isFav ? _TileBadge.checked : _TileBadge.add),
                        onTap: () => _editMode
                            ? _toggleFeature(item.id)
                            : _openFeature(item.id),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                const Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: HelavioColors.muted,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Ketuk Atur untuk mengganti 4 pintasan yang tampil di Beranda.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: HelavioColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_editMode)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: HelavioColors.dockShadow,
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: HelavioColors.tealDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Simpan Susunan',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

enum _TileBadge { none, remove, add, checked }

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.item,
    required this.badge,
    required this.onTap,
  });

  final HelavioFeatureItem item;
  final _TileBadge badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: item.tint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(item.icon, color: item.iconColor, size: 22),
              ),
              if (badge != _TileBadge.none)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: switch (badge) {
                        _TileBadge.remove => HelavioColors.danger,
                        _TileBadge.checked => HelavioColors.tealDark,
                        _TileBadge.add => Colors.white,
                        _TileBadge.none => Colors.transparent,
                      },
                      shape: BoxShape.circle,
                      border: badge == _TileBadge.add
                          ? Border.all(color: HelavioColors.tealDark)
                          : null,
                    ),
                    child: Icon(
                      switch (badge) {
                        _TileBadge.remove => Icons.remove_rounded,
                        _TileBadge.checked => Icons.check_rounded,
                        _TileBadge.add => Icons.add_rounded,
                        _TileBadge.none => Icons.circle,
                      },
                      size: 12,
                      color: badge == _TileBadge.add
                          ? HelavioColors.tealDark
                          : Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: HelavioColors.ink,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
