import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/helavio_theme.dart';
import '../widgets/helavio_customer_service.dart';
import '../widgets/helavio_feature_icon.dart';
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
      if (saved != null && saved.length == 4) {
        final validIds = allFeatures.map((e) => e.id).toSet();
        if (saved.every(validIds.contains)) {
          return List<String>.from(saved);
        }
      }
    } catch (_) {}
    return List<String>.from(defaultFavorites);
  }

  static void openFeature(
    BuildContext context,
    String id, {
    VoidCallback? onNotifications,
    bool popBeforeNotifications = false,
  }) {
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
        if (onNotifications != null) {
          if (popBeforeNotifications && Navigator.canPop(context)) {
            Navigator.pop(context);
          }
          onNotifications();
        }
      case 'bantuan':
        showHelavioCustomerService(context);
    }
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
    Navigator.of(context).pop(List<String>.from(_favorites));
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
            content: Text(
              'Maksimal 4 fitur favorit. Hapus satu terlebih dulu.',
            ),
          ),
        );
      }
    });
  }

  void _showInfoDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pintasan Beranda'),
        content: const Text(
          'Ketuk tombol Atur untuk memilih 4 fitur favorit yang akan langsung tampil pada kartu pintasan di Beranda.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: FilledButton.styleFrom(
              backgroundColor: HelavioColors.tealDark,
            ),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HelavioColors.canvas,
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: HelavioColors.headerGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                child: Row(
                  children: [
                    Material(
                      color: const Color(0xFF09544A),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          if (_editMode) {
                            setState(() => _editMode = false);
                            _load();
                          } else {
                            Navigator.of(context).pop(
                              List<String>.from(_favorites),
                            );
                          }
                        },
                        child: SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(
                            _editMode
                                ? Icons.close_rounded
                                : Icons.arrow_back_ios_new_rounded,
                            color: Colors.white,
                            size: _editMode ? 19 : 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _editMode ? 'Ubah Fitur Favorit' : 'Atur Fitur',
                        style: const TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    if (_editMode)
                      Material(
                        color: const Color(0xFF09544A),
                        borderRadius: BorderRadius.circular(999),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => setState(
                            () => _favorites = List<String>.from(
                              AturFiturScreen.defaultFavorites,
                            ),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            child: Text(
                              'Reset',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      Material(
                        color: const Color(0xFF09544A),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _showInfoDialog,
                          child: const SizedBox(
                            width: 36,
                            height: 36,
                            child: Icon(
                              Icons.info_outline_rounded,
                              color: Colors.white,
                              size: 19,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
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
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: HelavioColors.ink,
                        ),
                      ),
                    ),
                    if (_editMode)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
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
                      Material(
                        color: const Color(0xFFE5F3F1),
                        borderRadius: BorderRadius.circular(999),
                        child: InkWell(
                          key: const ValueKey('atur-fitur-edit-button'),
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => setState(() => _editMode = true),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.edit_outlined,
                                  size: 14,
                                  color: HelavioColors.tealDark,
                                ),
                                SizedBox(width: 5),
                                Text(
                                  'Atur',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: HelavioColors.tealDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: HelavioColors.border),
                    boxShadow: HelavioColors.cardShadow,
                  ),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _editMode ? 4 : _favorites.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 0.78,
                        ),
                    itemBuilder: (context, i) {
                      if (i >= _favorites.length) {
                        return const _EmptySlotTile();
                      }
                      final item = AturFiturScreen.byId(_favorites[i]);
                      return _FeatureTile(
                        key: ValueKey('fav-feature-${item.id}'),
                        item: item,
                        badge: _editMode ? _TileBadge.remove : _TileBadge.none,
                        onTap: () => _editMode
                            ? _toggleFeature(item.id)
                            : AturFiturScreen.openFeature(
                                context,
                                item.id,
                                onNotifications: widget.onNotifications,
                                popBeforeNotifications: true,
                              ),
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
                          fontSize: 15,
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
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: HelavioColors.border),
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
                          childAspectRatio: 0.76,
                        ),
                    itemBuilder: (context, i) {
                      final item = AturFiturScreen.allFeatures[i];
                      final isFav = _favorites.contains(item.id);
                      return _FeatureTile(
                        key: ValueKey('all-feature-${item.id}'),
                        item: item,
                        badge: !_editMode
                            ? _TileBadge.none
                            : (isFav ? _TileBadge.checked : _TileBadge.add),
                        onTap: () => _editMode
                            ? _toggleFeature(item.id)
                            : AturFiturScreen.openFeature(
                                context,
                                item.id,
                                onNotifications: widget.onNotifications,
                                popBeforeNotifications: true,
                              ),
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
                    key: const ValueKey('atur-fitur-save-button'),
                    onPressed: _favorites.length == 4 ? _save : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: HelavioColors.tealDark,
                      disabledBackgroundColor: HelavioColors.tealDark
                          .withValues(alpha: 0.35),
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

class _EmptySlotTile extends StatelessWidget {
  const _EmptySlotTile();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: const Color(0xFFF3F8F7),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: const Color(0xFFC5DDD9),
              width: 1.2,
            ),
          ),
          child: const Icon(
            Icons.add_rounded,
            color: Color(0xFF91B7B1),
            size: 20,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Kosong',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: HelavioColors.subtle,
          ),
        ),
      ],
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    super.key,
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
              HelavioFigmaFeatureIcon(
                featureId: item.id,
                size: 52,
                borderRadius: 15,
              ),
              if (badge != _TileBadge.none)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: switch (badge) {
                        _TileBadge.remove => HelavioColors.danger,
                        _TileBadge.checked => HelavioColors.tealDark,
                        _TileBadge.add => Colors.white,
                        _TileBadge.none => Colors.transparent,
                      },
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: badge == _TileBadge.add
                            ? HelavioColors.tealDark
                            : Colors.white,
                        width: 1.5,
                      ),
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
              height: 1.18,
            ),
          ),
        ],
      ),
    );
  }
}
