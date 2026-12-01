import 'package:flutter/material.dart';

/// Timing for the home skeleton. Smaller = faster sweep.
const homeShimmerDuration = Duration(milliseconds: 1600);
const homeRevealDuration = Duration(milliseconds: 240);

/// Figma Loading (2053:628), completed with mint placeholders for remote images.
/// One paint-only ticker per region; no rebuilding the home or shader layers.
class HelavioHomeSkeleton extends StatefulWidget {
  final bool balance;
  const HelavioHomeSkeleton({super.key, this.balance = false});

  @override
  State<HelavioHomeSkeleton> createState() => _HelavioHomeSkeletonState();
}

class _HelavioHomeSkeletonState extends State<HelavioHomeSkeleton>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: homeShimmerDuration,
  );
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  void _sync() {
    final animate =
        _foreground &&
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    if (animate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!animate) {
      _controller.stop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.balance ? 'Memuat informasi akun' : 'Memuat artikel terbaru',
    liveRegion: true,
    child: RepaintBoundary(
      child: CustomPaint(
        key: ValueKey(widget.balance ? 'balance-skeleton' : 'article-skeleton'),
        painter: _SkeletonPainter(_controller, balance: widget.balance),
        child: const SizedBox.expand(),
      ),
    ),
  );

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }
}

class _SkeletonPainter extends CustomPainter {
  final Animation<double> phase;
  final bool balance;
  _SkeletonPainter(this.phase, {required this.balance}) : super(repaint: phase);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final path = Path();
    void block(double x, double y, double w, double h, [double radius = 5]) {
      path.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          Radius.circular(radius),
        ),
      );
    }

    if (balance) {
      // Relative to the balance card at (38,81), retaining its divider/actions.
      block(14, 32, 155, 16);
      block(287, 15, 22, 8);
    } else {
      // Positions match the loaded article layout: no jumps when data arrives.
      block(26, 12, 96, 14);
      block(26, 44, 349, 151, 10);
      block(26, 203, 336, 11);
      block(26, 218, 258, 9);
      block(26, 233, 50, 9);
      for (var i = 0; i < 3; i++) {
        final x = 26.0 + i * 142;
        block(x, 274, 132, 81, 6);
        block(x + 6, 364, 116, 7);
        block(x + 6, 376, 106, 7);
        block(x + 6, 388, 78, 7);
      }
      block(305, 420, 62, 9);
      canvas.drawLine(
        const Offset(26, 255),
        const Offset(375, 255),
        Paint()..color = const Color(0xFFE2ECE9),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = balance ? const Color(0xFF70AFA5) : const Color(0xFFE3EFEC),
    );
    final center = -220 + phase.value * (size.width + 440);
    final gradient = LinearGradient(
      colors: [
        Colors.white.withValues(alpha: 0),
        Colors.white.withValues(alpha: balance ? 0.28 : 0.72),
        Colors.white.withValues(alpha: 0),
      ],
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = gradient.createShader(
          Rect.fromLTWH(center - 130, 0, 260, size.height),
        ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SkeletonPainter oldDelegate) =>
      oldDelegate.balance != balance || oldDelegate.phase != phase;
}
