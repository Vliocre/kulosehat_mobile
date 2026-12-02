import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Exact exported Figma feature icon tile (Figma 2140:386 / 2140:533).
class HelavioFigmaFeatureIcon extends StatelessWidget {
  const HelavioFigmaFeatureIcon({
    super.key,
    required this.featureId,
    this.size = 52,
    this.borderRadius,
  });

  final String featureId;
  final double size;
  final double? borderRadius;

  static const Set<String> _validIds = {
    'alice',
    'bmi',
    'topik',
    'artikel',
    'keluhan',
    'riwayat',
    'faskes',
    'pesan',
    'panduan',
    'notifikasi',
    'langganan',
    'bantuan',
  };

  static String assetPath(String id) {
    final safeId = _validIds.contains(id) ? id : 'panduan';
    return 'assets/figma/features/$safeId.svg';
  }

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? (size * 0.285);
    final svgSize = size * 0.68;
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF2FBFC), Color(0xFFE3F2F5)],
            ),
            border: Border.all(color: const Color(0xFFF4FCFF), width: 1),
          ),
          child: Center(
            child: SvgPicture.asset(
              assetPath(featureId),
              width: svgSize,
              height: svgSize,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}

/// Backwards-compatible 40x40 shortcut icon backed by the exported Figma SVGs.
class HelavioFeatureIcon extends StatelessWidget {
  final int index;
  final IconData? icon;
  final String? featureId;

  const HelavioFeatureIcon({
    super.key,
    required this.index,
    this.icon,
    this.featureId,
  }) : assert(index >= 0 && index < 4);

  static const _defaultIds = ['panduan', 'keluhan', 'pesan', 'langganan'];

  @override
  Widget build(BuildContext context) {
    return HelavioFigmaFeatureIcon(
      featureId: featureId ?? _defaultIds[index],
      size: 40,
      borderRadius: 11,
    );
  }
}
