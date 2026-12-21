import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/helavio_theme.dart';
import 'helavio_shared_transition.dart';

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
/// on the right, with smooth morphing open/close animation (Figma 105:18, 2146:2261, 2146:2075).
class HelavioHomeNavigation extends StatefulWidget {
  final ValueChanged<int> onTap;
  final int currentIndex;
  final bool collapsed;
  final VoidCallback? onExpand;
  final VoidCallback? onCollapse;
  final int unreadCount;

  const HelavioHomeNavigation({
    super.key,
    required this.onTap,
    this.currentIndex = 0,
    this.collapsed = false,
    this.onExpand,
    this.onCollapse,
    this.unreadCount = 0,
  }) : assert(currentIndex >= -1 && currentIndex < 5);

  @override
  State<HelavioHomeNavigation> createState() => _HelavioHomeNavigationState();
}

class _HelavioHomeNavigationState extends State<HelavioHomeNavigation>
    with SingleTickerProviderStateMixin {
  static const _tabs = [
    (0, 'Home', Icons.home_outlined, Icons.home_rounded),
    (1, 'Artikel', Icons.article_outlined, Icons.article_rounded),
    (3, 'BMI', Icons.monitor_weight_outlined, Icons.monitor_weight_rounded),
    (4, 'Akun', Icons.person_outline_rounded, Icons.person_rounded),
  ];

  static const double _barHeight = 56.0;
  static const double _collapsedSize = 56.0;
  static const double _aliceSize = 56.0;
  static const double _gap = 10.0;

  late final AnimationController _controller;
  late final Animation<double> _widthCurve;
  late final Animation<double> _collapsedFade;
  late final Animation<double> _expandedFade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
      reverseDuration: const Duration(milliseconds: 300),
      value: widget.collapsed ? 0.0 : 1.0,
    );
    _widthCurve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInOutCubic,
    );
    _collapsedFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.42, curve: Curves.easeOut),
      reverseCurve: const Interval(0.0, 0.45, curve: Curves.easeIn),
    );
    _expandedFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.28, 1.0, curve: Curves.easeOutCubic),
      reverseCurve: const Interval(0.25, 0.95, curve: Curves.easeInCubic),
    );
  }

  @override
  void didUpdateWidget(covariant HelavioHomeNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.collapsed != widget.collapsed) {
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      if (reduceMotion) {
        _controller.value = widget.collapsed ? 0.0 : 1.0;
      } else if (widget.collapsed) {
        _controller.reverse();
      } else {
        _controller.forward();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tabAnimDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: SizedBox(
          height: _barHeight,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : MediaQuery.sizeOf(context).width - 32;
              final maxPillWidth = math.max(
                _collapsedSize,
                availableWidth - _aliceSize - _gap,
              );

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          final progress = _widthCurve.value;
                          final currentWidth =
                              lerpDouble(
                                _collapsedSize,
                                maxPillWidth,
                                progress,
                              ) ??
                              _collapsedSize;
                          final collapsedOpacity = (1.0 - _collapsedFade.value)
                              .clamp(0.0, 1.0);
                          final expandedOpacity = _expandedFade.value.clamp(
                            0.0,
                            1.0,
                          );
                          final showCollapsedLayer = !_controller.isCompleted;
                          final showExpandedLayer = !_controller.isDismissed;

                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: currentWidth,
                                height: _barHeight,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(
                                    alpha: lerpDouble(0.95, 0.92, progress)!,
                                  ),
                                  borderRadius: BorderRadius.circular(28),
                                  boxShadow: [
                                    BoxShadow(
                                      color: HelavioColors.ink.withValues(
                                        alpha: lerpDouble(
                                          0.14,
                                          0.10,
                                          progress,
                                        )!,
                                      ),
                                      blurRadius: lerpDouble(
                                        16,
                                        20,
                                        progress,
                                      )!,
                                      offset: Offset(
                                        0,
                                        lerpDouble(6, 8, progress)!,
                                      ),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(28),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                      sigmaX: 16,
                                      sigmaY: 16,
                                    ),
                                    child: Stack(
                                      alignment: Alignment.centerRight,
                                      children: [
                                        if (showExpandedLayer)
                                          IgnorePointer(
                                            ignoring: widget.collapsed,
                                            child: Opacity(
                                              opacity: expandedOpacity,
                                              child: Transform.translate(
                                                offset: Offset(
                                                  24.0 *
                                                      (1.0 - expandedOpacity),
                                                  0,
                                                ),
                                                child:
                                                    _buildExpandedPillContent(
                                                      maxPillWidth,
                                                      tabAnimDuration,
                                                    ),
                                              ),
                                            ),
                                          ),
                                        if (showCollapsedLayer)
                                          IgnorePointer(
                                            ignoring: !widget.collapsed,
                                            child: Opacity(
                                              opacity: collapsedOpacity,
                                              child: Transform.scale(
                                                scale:
                                                    0.72 +
                                                    0.28 * collapsedOpacity,
                                                child: Transform.rotate(
                                                  angle:
                                                      (1.0 - collapsedOpacity) *
                                                      (math.pi / 4),
                                                  child:
                                                      _buildCollapsedTrigger(),
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              if (widget.unreadCount > 0 && collapsedOpacity > 0)
                                Positioned(
                                  right: -2,
                                  top: -2,
                                  child: IgnorePointer(
                                    child: Transform.scale(
                                      scale: collapsedOpacity,
                                      child: Opacity(
                                        opacity: collapsedOpacity,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 1,
                                          ),
                                          decoration: const BoxDecoration(
                                            color: HelavioColors.danger,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            widget.unreadCount > 9
                                                ? '9+'
                                                : '${widget.unreadCount}',
                                            style: const TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: _gap),
                  _buildAliceCircle(),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedPillContent(double fullWidth, Duration duration) {
    final innerWidth = math.max(_collapsedSize, fullWidth - 2);
    return OverflowBox(
      alignment: Alignment.centerRight,
      minWidth: innerWidth,
      maxWidth: innerWidth,
      minHeight: _barHeight - 2,
      maxHeight: _barHeight - 2,
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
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
              if (widget.onCollapse != null) ...[
                const SizedBox(width: 2),
                Semantics(
                  button: true,
                  label: 'Tutup menu navigasi',
                  child: InkWell(
                    key: const ValueKey('helavio-nav-collapse'),
                    onTap: widget.onCollapse,
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: HelavioColors.softTint,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: HelavioColors.tealDark,
                      ),
                    ),
                  ),
                ),
              ],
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
    final active = widget.currentIndex == index;
    return Semantics(
      button: true,
      label: label,
      selected: active,
      child: InkWell(
        key: ValueKey('helavio-nav-$index'),
        onTap: () => widget.onTap(index),
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: active ? HelavioColors.softTint : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    active ? activeIcon : icon,
                    size: active ? 20 : 21,
                    color: active ? HelavioColors.tealDark : HelavioColors.muted,
                  ),
                  if (widget.unreadCount > 0 && (index == 0 || index == 4))
                    Positioned(
                      right: -5,
                      top: -4,
                      child: Container(
                        key: ValueKey('helavio-nav-unread-$index'),
                        constraints: const BoxConstraints(
                          minWidth: 14,
                          minHeight: 14,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: const BoxDecoration(
                          color: HelavioColors.danger,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          widget.unreadCount > 9
                              ? '9+'
                              : '${widget.unreadCount}',
                          style: const TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (active) ...[
                const SizedBox(height: 1),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9.5,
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

  Widget _buildCollapsedTrigger() {
    return SizedBox(
      width: _collapsedSize - 2,
      height: _barHeight - 2,
      child: Semantics(
        button: true,
        label: 'Buka menu navigasi',
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            key: const ValueKey('helavio-nav-expand'),
            customBorder: const CircleBorder(),
            onTap: widget.onExpand,
            child: const Center(
              child: Icon(
                Icons.grid_view_rounded,
                color: HelavioColors.tealDark,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAliceCircle() {
    return Semantics(
      button: true,
      label: 'Alice AI',
      selected: widget.currentIndex == 2,
      child: HelavioHero(
        tag: 'helavio-alice-orb',
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          elevation: 6,
          shadowColor: HelavioColors.tealDark.withValues(alpha: 0.35),
          child: InkWell(
            key: const ValueKey('helavio-nav-2'),
            onTap: () => widget.onTap(2),
            customBorder: const CircleBorder(),
            child: Ink(
              width: _aliceSize,
              height: _aliceSize,
              decoration: const BoxDecoration(
                gradient: HelavioColors.headerGradient,
                shape: BoxShape.circle,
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
      ),
    );
  }
}
