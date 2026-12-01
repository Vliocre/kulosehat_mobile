import 'package:flutter/material.dart';

/// Lightweight vector tiles inspired by the pastel service-menu reference.
/// Kept at 40 × 40 so the existing menu spacing and hit targets do not change.
class HelavioFeatureIcon extends StatelessWidget {
  final int index;
  final IconData? icon;
  const HelavioFeatureIcon({super.key, required this.index, this.icon})
    : assert(index >= 0 && index < 4);

  static const _icons = [
    Icons.menu_book_rounded,
    Icons.medical_information_rounded,
    Icons.forum_rounded,
    Icons.workspace_premium_rounded,
  ];
  static const _badges = [
    Icons.check_rounded,
    Icons.add_rounded,
    Icons.more_horiz_rounded,
    Icons.star_rounded,
  ];
  static const _colors = [
    [Color(0xFF79D4F3), Color(0xFF329ED2)],
    [Color(0xFF84E6BB), Color(0xFF32B78B)],
    [Color(0xFF75DFD8), Color(0xFF20AFA8)],
    [Color(0xFFFFD980), Color(0xFFF2AA43)],
  ];

  @override
  Widget build(BuildContext context) {
    final colors = _colors[index];
    return ExcludeSemantics(
      child: SizedBox(
        width: 40,
        height: 40,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF2FBFF), Color(0xFFDDF1F8)],
            ),
            border: Border.all(color: const Color(0xFFF4FCFF)),
          ),
          child: Stack(
            children: [
              // A translucent rear layer gives the small illustration depth.
              Positioned(
                left: 6,
                top: 6,
                width: 23,
                height: 25,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.first.withValues(alpha: .30),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              Positioned(
                left: 9,
                top: 9,
                width: 24,
                height: 25,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: colors,
                    ),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .65),
                      width: .7,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colors.last.withValues(alpha: .23),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    icon ?? _icons[index],
                    size: 18,
                    color: Colors.white,
                  ),
                ),
              ),
              Positioned(
                right: 3,
                bottom: 3,
                width: 12,
                height: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.last,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFF1FBFF),
                      width: 1.2,
                    ),
                  ),
                  child: Icon(_badges[index], size: 8, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
