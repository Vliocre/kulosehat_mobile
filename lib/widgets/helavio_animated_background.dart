import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Animated Helavio green background inspired by the website's living
/// aurora glows, soft bokeh orbs, thin rings, 45-degree gliding comet-lines,
/// and pulsing hollow cross strips.
class HelavioAnimatedBackground extends StatefulWidget {
  const HelavioAnimatedBackground({super.key, this.child});

  final Widget? child;

  @override
  State<HelavioAnimatedBackground> createState() =>
      _HelavioAnimatedBackgroundState();
}

class _HelavioAnimatedBackgroundState extends State<HelavioAnimatedBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion && _controller.isAnimating) {
      _controller.stop();
    } else if (!reduceMotion && !_controller.isAnimating) {
      _controller.repeat();
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // Base Helavio emerald-teal gradient
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF074940),
                Color(0xFF0B6357),
                Color(0xFF0F796B),
                Color(0xFF138B7A),
              ],
              stops: [0.0, 0.36, 0.72, 1.0],
            ),
          ),
        ),
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _HelavioMotionPainter(
                  progress: reduceMotion ? 0.25 : _controller.value,
                ),
                size: Size.infinite,
              );
            },
          ),
        ),
        if (widget.child != null) widget.child!,
      ],
    );
  }
}

class _HelavioMotionPainter extends CustomPainter {
  const _HelavioMotionPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress * 2 * math.pi;
    final w = size.width;
    final h = size.height;

    _paintAuroraGlows(canvas, size, t);
    _paintBokehOrbs(canvas, w, h, t);
    _paintThinRings(canvas, w, h, t);
    _paintDiagonalComets(canvas, w, h, progress);
    _paintCrossStrips(canvas, w, h, t);
  }

  void _paintAuroraGlows(Canvas canvas, Size size, double t) {
    final w = size.width;
    final h = size.height;

    final glows = [
      (
        Offset(
          w * (0.18 + 0.10 * math.sin(t)),
          h * (0.16 + 0.08 * math.cos(t * 0.8)),
        ),
        w * 0.72,
        const Color(0xFF4CE0C1).withValues(alpha: 0.24),
      ),
      (
        Offset(
          w * (0.86 + 0.09 * math.cos(t * 0.9)),
          h * (0.34 + 0.10 * math.sin(t * 1.1)),
        ),
        w * 0.68,
        const Color(0xFF99F6E4).withValues(alpha: 0.18),
      ),
      (
        Offset(
          w * (0.35 + 0.12 * math.sin(t * 0.7 + 1.4)),
          h * (0.84 + 0.08 * math.cos(t * 0.9 + 0.6)),
        ),
        w * 0.78,
        const Color(0xFF10B981).withValues(alpha: 0.24),
      ),
    ];

    for (final (center, radius, color) in glows) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0.0)],
          stops: const [0.0, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }
  }

  void _paintBokehOrbs(Canvas canvas, double w, double h, double t) {
    final orbs = [
      (
        Offset(w * 0.06 + 14 * math.sin(t), h * 0.22 + 18 * math.cos(t)),
        w * 0.22,
        const Color(0xFFFFFFFF).withValues(alpha: 0.10),
        const Color(0xFF6EE7C8).withValues(alpha: 0.03),
      ),
      (
        Offset(
          w * 0.84 + 16 * math.cos(t * 1.1),
          h * 0.14 + 14 * math.sin(t * 0.9),
        ),
        w * 0.18,
        const Color(0xFF99F6E4).withValues(alpha: 0.14),
        const Color(0xFFFFFFFF).withValues(alpha: 0.03),
      ),
      (
        Offset(
          w * 0.18 + 12 * math.cos(t + 1.2),
          h * 0.74 + 16 * math.sin(t * 1.2),
        ),
        w * 0.15,
        const Color(0xFF6EE7C8).withValues(alpha: 0.13),
        const Color(0xFFFFFFFF).withValues(alpha: 0.02),
      ),
      (
        Offset(
          w * 0.92 + 18 * math.sin(t * 0.8 + 2.0),
          h * 0.68 + 14 * math.cos(t * 0.9),
        ),
        w * 0.24,
        const Color(0xFFFFFFFF).withValues(alpha: 0.09),
        const Color(0xFF14B89A).withValues(alpha: 0.02),
      ),
      (
        Offset(
          w * 0.56 + 10 * math.sin(t * 1.3),
          h * 0.95 + 14 * math.cos(t),
        ),
        w * 0.26,
        const Color(0xFFA7F3D0).withValues(alpha: 0.11),
        const Color(0xFFFFFFFF).withValues(alpha: 0.02),
      ),
    ];

    for (final (center, radius, startColor, endColor) in orbs) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [startColor, endColor],
        ).createShader(rect);
      canvas.drawCircle(center, radius, paint);
    }
  }

  void _paintThinRings(Canvas canvas, double w, double h, double t) {
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..color = Colors.white.withValues(alpha: 0.24);

    // Large sweeping perimeter rings
    canvas.drawCircle(
      Offset(-w * 0.06 + 10 * math.sin(t), h * 0.34 + 12 * math.cos(t)),
      w * 0.30,
      ringPaint,
    );
    canvas.drawCircle(
      Offset(w * 1.04 + 10 * math.cos(t * 0.9), h * 0.78 + 12 * math.sin(t)),
      w * 0.28,
      ringPaint,
    );
    canvas.drawCircle(
      Offset(w * 0.88 + 8 * math.sin(t * 1.1), h * 0.04 + 8 * math.cos(t)),
      w * 0.18,
      ringPaint,
    );

    // Small crisp floating rings & dots
    final smallRingPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..color = Colors.white.withValues(alpha: 0.36);

    final smallRings = [
      (Offset(w * 0.24, h * 0.14 + 8 * math.sin(t + 0.5)), 8.0),
      (Offset(w * 0.76, h * 0.25 + 9 * math.cos(t + 1.1)), 12.0),
      (Offset(w * 0.16, h * 0.62 + 8 * math.sin(t + 2.2)), 10.0),
      (Offset(w * 0.82, h * 0.60 + 7 * math.cos(t + 2.8)), 7.0),
      (Offset(w * 0.34, h * 0.86 + 8 * math.sin(t + 0.9)), 11.0),
    ];
    for (final (center, radius) in smallRings) {
      canvas.drawCircle(center, radius, smallRingPaint);
    }
  }

  void _paintDiagonalComets(Canvas canvas, double w, double h, double p) {
    // 45-degree diagonal gliding comet lines matching website background
    final comets = [
      // Top-left gliding SE
      (
        Offset(w * -0.05, h * 0.04),
        const Offset(1, 1),
        w * 0.38,
        (p * 1.0) % 1.0,
        2.0,
      ),
      (
        Offset(w * 0.06, h * -0.02),
        const Offset(1, 1),
        w * 0.26,
        (p * 1.0 + 0.45) % 1.0,
        1.5,
      ),
      // Top-right gliding SE
      (
        Offset(w * 0.72, h * -0.02),
        const Offset(1, 1),
        w * 0.30,
        (p * 1.0 + 0.22) % 1.0,
        1.8,
      ),
      // Bottom-left gliding NE
      (
        Offset(w * -0.06, h * 0.92),
        const Offset(1, -1),
        w * 0.34,
        (p * 1.0 + 0.62) % 1.0,
        1.8,
      ),
      // Bottom-right gliding NW
      (
        Offset(w * 1.05, h * 0.96),
        const Offset(-1, -1),
        w * 0.36,
        (p * 1.0 + 0.34) % 1.0,
        2.0,
      ),
    ];

    for (final (origin, dir, length, phase, stroke) in comets) {
      final norm = math.sqrt(dir.dx * dir.dx + dir.dy * dir.dy);
      final ux = dir.dx / norm;
      final uy = dir.dy / norm;

      final travel = (phase - 0.5) * 44.0;
      final start = Offset(origin.dx + ux * travel, origin.dy + uy * travel);
      final end = Offset(start.dx + ux * length, start.dy + uy * length);

      final fade = math.sin(phase * math.pi).clamp(0.18, 1.0);

      final linePaint = Paint()
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.02),
            Colors.white.withValues(alpha: 0.44 * fade),
            Colors.white.withValues(alpha: 0.78 * fade),
          ],
        ).createShader(Rect.fromPoints(start, end));

      canvas.drawLine(start, end, linePaint);

      final dotPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.85 * fade);
      canvas.drawCircle(end, stroke * 1.65, dotPaint);
    }
  }

  void _paintCrossStrips(Canvas canvas, double w, double h, double t) {
    // Top horizontal 5-cross strip
    final topBaseX = w * 0.30;
    final topY = h * 0.095;
    for (var i = 0; i < 5; i++) {
      final pulse = 0.24 + 0.28 * (0.5 + 0.5 * math.sin(t * 2 - i * 0.65));
      _drawCross(
        canvas,
        Offset(topBaseX + i * 24.0, topY),
        6.2,
        Colors.white.withValues(alpha: pulse),
      );
    }

    // Bottom-right horizontal 5-cross strip
    final botBaseX = w * 0.56;
    final botY = h * 0.915;
    for (var i = 0; i < 5; i++) {
      final pulse = 0.22 + 0.28 * (0.5 + 0.5 * math.sin(t * 2 + 1.3 - i * 0.65));
      _drawCross(
        canvas,
        Offset(botBaseX + i * 24.0, botY),
        6.2,
        Colors.white.withValues(alpha: pulse),
      );
    }

    // Left vertical 4-cross strip
    final leftX = w * 0.08;
    final leftBaseY = h * 0.44;
    for (var i = 0; i < 4; i++) {
      final pulse = 0.20 + 0.25 * (0.5 + 0.5 * math.sin(t * 2 + 2.4 - i * 0.7));
      _drawCross(
        canvas,
        Offset(leftX, leftBaseY + i * 24.0),
        5.8,
        Colors.white.withValues(alpha: pulse),
      );
    }
  }

  void _drawCross(Canvas canvas, Offset center, double halfSize, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(center.dx - halfSize, center.dy - halfSize),
      Offset(center.dx + halfSize, center.dy + halfSize),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx + halfSize, center.dy - halfSize),
      Offset(center.dx - halfSize, center.dy + halfSize),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _HelavioMotionPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
