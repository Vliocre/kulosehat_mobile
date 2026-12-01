import 'package:flutter/material.dart';

/// Unified Helavio Deep Clinical Teal palette matched to Figma Page 1.
class HelavioColors {
  static const tealDark = Color(0xFF0B6357);
  static const teal = Color(0xFF0F796B);
  static const tealBright = Color(0xFF149181);
  static const canvas = Color(0xFFF4F8F7);
  static const surface = Color(0xFFFFFFFF);
  static const softTint = Color(0xFFEEF5F3);
  static const softTintAlt = Color(0xFFE7F3F0);
  static const border = Color(0xFFDDEAE6);
  static const divider = Color(0xFFE6EFEA);
  static const ink = Color(0xFF0F2623);
  static const muted = Color(0xFF526A65);
  static const subtle = Color(0xFF7B938D);
  static const danger = Color(0xFFD92D20);
  static const dangerSoft = Color(0xFFFEE4E2);
  static const dangerInk = Color(0xFFB42318);
  static const successSoft = Color(0xFFDCFCE7);
  static const successInk = Color(0xFF166534);
  static const warningSoft = Color(0xFFFEF3C7);
  static const warningInk = Color(0xFF92400E);
  static const goldSoft = Color(0xFFFFF7E6);
  static const goldBorder = Color(0xFFF5D08A);

  static const headerGradient = LinearGradient(
    colors: [tealDark, teal],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: teal.withValues(alpha: 0.06),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
  ];

  static List<BoxShadow> dockShadow = [
    BoxShadow(
      color: ink.withValues(alpha: 0.08),
      blurRadius: 16,
      offset: const Offset(0, -4),
    ),
  ];
}
