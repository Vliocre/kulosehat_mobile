import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Cached illustration animated only through transforms, not per-frame decoding.
class HelavioWelcomeHero extends StatefulWidget {
  final bool active;
  const HelavioWelcomeHero({super.key, this.active = true});
  @override
  State<HelavioWelcomeHero> createState() => _HelavioWelcomeHeroState();
}

class _HelavioWelcomeHeroState extends State<HelavioWelcomeHero>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // Decrease this duration for a faster complete float/breath cycle.
  static const motionDuration = Duration(milliseconds: 4200);
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: motionDuration,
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

  @override
  void didUpdateWidget(covariant HelavioWelcomeHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  void _sync() {
    if (widget.active &&
        _foreground &&
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context)) {
      if (!_motion.isAnimating) _motion.repeat();
    } else {
      _motion.stop();
    }
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: AnimatedBuilder(
        animation: _motion,
        child: RepaintBoundary(
          child: Image.asset(
            'assets/icon/helavio_welcome_flat.png',
            key: const ValueKey('welcome-character'),
            cacheWidth: 1100,
            fit: BoxFit.contain,
          ),
        ),
        builder: (context, child) {
          final phase = _motion.value * math.pi * 2;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 12,
                right: 12,
                top: 44,
                bottom: 0,
                child: Transform.translate(
                  key: const ValueKey('hero-motion'),
                  offset: Offset(0, math.sin(phase) * 5),
                  child: Transform.rotate(
                    angle: math.sin(phase) * .012,
                    child: child,
                  ),
                ),
              ),
              _bubble(
                28,
                35,
                phase,
                Icons.favorite_rounded,
                const Color(0xFFF4818B),
              ),
              _bubble(
                291,
                24,
                phase + 2,
                Icons.health_and_safety_rounded,
                const Color(0xFF0F796B),
              ),
              _bubble(
                167,
                0,
                phase + 4,
                Icons.monitor_heart_outlined,
                const Color(0xFF35AFCB),
              ),
            ],
          );
        },
      ),
    ),
  );
  Widget _bubble(
    double x,
    double y,
    double phase,
    IconData icon,
    Color color,
  ) => Positioned(
    left: x,
    top: y,
    child: Transform.translate(
      offset: Offset(0, math.sin(phase) * 7),
      child: Transform.rotate(
        angle: math.sin(phase) * .08,
        child: Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(
                color: Color(0x160F796B),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: color, size: 26),
        ),
      ),
    ),
  );
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _motion.dispose();
    super.dispose();
  }
}
