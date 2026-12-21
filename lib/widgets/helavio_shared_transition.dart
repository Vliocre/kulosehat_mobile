import 'package:flutter/material.dart';

/// Shared-element / Material 3 Shared-Axis Z page transition used globally
/// across Helavio so every screen push & pop feels continuous and pairs
/// cleanly with Hero shared elements.
class HelavioSharedElementPageTransitionsBuilder extends PageTransitionsBuilder {
  const HelavioSharedElementPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }

    final incomingFade = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.0, 0.70, curve: Curves.easeOutCubic),
      reverseCurve: const Interval(0.20, 1.0, curve: Curves.easeInCubic),
    );

    final incomingScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );

    final incomingSlide =
        Tween<Offset>(begin: const Offset(0.0, 0.024), end: Offset.zero)
            .animate(
              CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
                reverseCurve: Curves.easeInCubic,
              ),
            );

    final outgoingScale = Tween<double>(begin: 1.0, end: 0.965).animate(
      CurvedAnimation(
        parent: secondaryAnimation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );

    final outgoingFade = Tween<double>(begin: 1.0, end: 0.88).animate(
      CurvedAnimation(
        parent: secondaryAnimation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );

    return FadeTransition(
      opacity: outgoingFade,
      child: ScaleTransition(
        scale: outgoingScale,
        child: FadeTransition(
          opacity: incomingFade,
          child: SlideTransition(
            position: incomingSlide,
            child: ScaleTransition(scale: incomingScale, child: child),
          ),
        ),
      ),
    );
  }
}

/// Safe Material-arc Hero wrapper for shared elements across screens.
/// If [tag] is null or empty, renders [child] directly without wrapping.
class HelavioHero extends StatelessWidget {
  const HelavioHero({
    super.key,
    required this.tag,
    required this.child,
  });

  final String? tag;
  final Widget child;

  static RectTween _arcRectTween(Rect? begin, Rect? end) {
    return MaterialRectCenterArcTween(begin: begin, end: end);
  }

  static Widget _flightShuttle(
    BuildContext flightContext,
    Animation<double> animation,
    HeroFlightDirection flightDirection,
    BuildContext fromHeroContext,
    BuildContext toHeroContext,
  ) {
    final targetHero = toHeroContext.widget as Hero;
    return Material(
      type: MaterialType.transparency,
      child: targetHero.child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final resolvedTag = tag?.trim() ?? '';
    if (resolvedTag.isEmpty) return child;

    return Hero(
      tag: resolvedTag,
      createRectTween: _arcRectTween,
      flightShuttleBuilder: _flightShuttle,
      child: child,
    );
  }
}

/// Preserves state for each tab via IndexedStack (so an inactive higher-index
/// tab can never paint over the active tab) while animating each switch with a
/// snappy shared-axis fade + glide motion.
class HelavioSharedTabSwitcher extends StatefulWidget {
  const HelavioSharedTabSwitcher({
    super.key,
    required this.currentIndex,
    required this.children,
    this.duration = const Duration(milliseconds: 220),
  });

  final int currentIndex;
  final List<Widget> children;
  final Duration duration;

  @override
  State<HelavioSharedTabSwitcher> createState() =>
      _HelavioSharedTabSwitcherState();
}

class _HelavioSharedTabSwitcherState extends State<HelavioSharedTabSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _previousIndex = 0;

  @override
  void initState() {
    super.initState();
    _previousIndex = widget.currentIndex;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant HelavioSharedTabSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _previousIndex = oldWidget.currentIndex;
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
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
    final movingForward = widget.currentIndex >= _previousIndex;
    final beginOffset = Offset(movingForward ? 0.025 : -0.025, 0.0);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_controller.value);
        final opacity = 0.72 + (0.28 * t);
        final offset = Offset.lerp(beginOffset, Offset.zero, t) ?? Offset.zero;
        return Opacity(
          opacity: opacity,
          child: FractionalTranslation(
            translation: offset,
            child: child,
          ),
        );
      },
      child: IndexedStack(
        index: widget.currentIndex.clamp(0, widget.children.length - 1),
        children: widget.children,
      ),
    );
  }
}
