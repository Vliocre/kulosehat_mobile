import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/helavio_theme.dart';

const helavioTeal = HelavioColors.teal;
String helavioAsset(String name, [String extension = 'svg']) =>
    'assets/figma/helavio_$name.$extension';

Widget helavioSvg(String name) => SvgPicture.asset(helavioAsset(name));
Widget helavioAt(
  double x,
  double y,
  double width,
  double height,
  Widget child,
) => Positioned(left: x, top: y, width: width, height: height, child: child);

Widget helavioText(
  String text,
  double size, {
  Color color = Colors.black,
  FontWeight weight = FontWeight.w500,
  int? lines,
  String family = 'Inter',
}) => Text(
  text,
  maxLines: lines,
  overflow: lines == null ? null : TextOverflow.ellipsis,
  style: TextStyle(
    fontFamily: family,
    fontSize: size,
    height: 1.2,
    color: color,
    fontWeight: weight,
    fontVariations: [FontVariation('wght', weight.value.toDouble())],
  ),
);

Future<void> showHelavioUnavailable(BuildContext context, String feature) =>
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(feature),
        content: const Text(
          'Fitur ini belum tersedia. Layanan backend belum terhubung.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );

/// Floating frosted-glass pill navigation + standalone Female Alice AI circle
/// on the right, with scroll-collapsed mini mode (Figma 105:18, 2146:2261, 2146:2075).
class HelavioHomeNavigation extends StatelessWidget {
  final ValueChanged<int> onTap;
  final int currentIndex;
  final bool collapsed;
  final VoidCallback? onExpand;
  final int unreadCount;

  const HelavioHomeNavigation({
    super.key,
    required this.onTap,
    this.currentIndex = 0,
    this.collapsed = false,
    this.onExpand,
    this.unreadCount = 0,
  }) : assert(currentIndex >= -1 && currentIndex < 5);

  static const _tabs = [
    (0, 'Home', Icons.home_outlined, Icons.home_rounded),
    (1, 'Artikel', Icons.article_outlined, Icons.article_rounded),
    (3, 'BMI', Icons.monitor_weight_outlined, Icons.monitor_weight_rounded),
    (4, 'Akun', Icons.person_outline_rounded, Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 240);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (collapsed)
              _buildCollapsedTrigger(animDuration)
            else
              Expanded(child: _buildExpandedPill(animDuration)),
            const SizedBox(width: 10),
            _buildAliceCircle(),
          ],
        ),
      ),
    );
  }

  Widget _buildExpandedPill(Duration duration) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.90),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: HelavioColors.border.withValues(alpha: 0.95),
            ),
            boxShadow: [
              BoxShadow(
                color: HelavioColors.ink.withValues(alpha: 0.10),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              for (final tab in _tabs)
                Expanded(
                  child: _buildTabItem(
                    index: tab.$1,
                    label: tab.$2,
                    icon: tab.$3,
                    activeIcon: tab.$4,
                    duration: duration,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabItem({
    required int index,
    required String label,
    required IconData icon,
    required IconData activeIcon,
    required Duration duration,
  }) {
    final active = currentIndex == index;
    return Semantics(
      button: true,
      label: label,
      selected: active,
      child: InkWell(
        key: ValueKey('helavio-nav-$index'),
        onTap: () => onTap(index),
        borderRadius: BorderRadius.circular(26),
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          height: 48,
          decoration: BoxDecoration(
            color: active ? HelavioColors.softTint : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                active ? activeIcon : icon,
                size: active ? 21 : 22,
                color: active ? HelavioColors.tealDark : HelavioColors.muted,
              ),
              if (active) ...[
                const SizedBox(height: 1),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: HelavioColors.tealDark,
                    height: 1.1,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCollapsedTrigger(Duration duration) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Material(
              color: Colors.white.withValues(alpha: 0.92),
              shape: CircleBorder(
                side: BorderSide(color: HelavioColors.border),
              ),
              elevation: 4,
              shadowColor: HelavioColors.ink.withValues(alpha: 0.14),
              child: InkWell(
                key: const ValueKey('helavio-nav-expand'),
                customBorder: const CircleBorder(),
                onTap: onExpand,
                child: const SizedBox(
                  width: 50,
                  height: 50,
                  child: Icon(
                    Icons.grid_view_rounded,
                    color: HelavioColors.tealDark,
                    size: 22,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (unreadCount > 0)
          Positioned(
            right: -1,
            top: -1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: const BoxDecoration(
                color: HelavioColors.danger,
                shape: BoxShape.circle,
              ),
              child: Text(
                unreadCount > 9 ? '9+' : '$unreadCount',
                style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAliceCircle() {
    return Semantics(
      button: true,
      label: 'Alice AI',
      selected: currentIndex == 2,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        elevation: 6,
        shadowColor: HelavioColors.tealDark.withValues(alpha: 0.35),
        child: InkWell(
          key: const ValueKey('helavio-nav-2'),
          onTap: () => onTap(2),
          customBorder: const CircleBorder(),
          child: Ink(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: HelavioColors.headerGradient,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.85),
                width: 2,
              ),
            ),
            child: Center(
              child: SvgPicture.asset(
                helavioAsset('mdi_face_woman'),
                width: 27,
                height: 27,
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
