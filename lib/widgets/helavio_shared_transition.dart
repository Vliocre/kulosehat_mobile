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

/// Preserves state for each tab (like IndexedStack) while animating transitions
/// between tabs with a subtle shared-axis fade + scale + slide motion.
class HelavioSharedTabSwitcher extends StatefulWidget {
  const HelavioSharedTabSwitcher({
    super.key,
    required this.currentIndex,
    required this.children,
    this.duration = const Duration(milliseconds: 280),
  });

  final int currentIndex;
  final List<Widget> children;
  final Duration duration;

  @override
  State<HelavioSharedTabSwitcher> createState() =>
      _HelavioSharedTabSwitcherState();
}

class _HelavioSharedTabSwitcherState extends State<HelavioSharedTabSwitcher> {
  int _previousIndex = 0;

  @override
  void didUpdateWidget(covariant HelavioSharedTabSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _previousIndex = oldWidget.currentIndex;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration = reduceMotion ? Duration.zero : widget.duration;
    final movingForward = widget.currentIndex >= _previousIndex;

    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _TabTransitionLayer(
            active: i == widget.currentIndex,
            movingForward: movingForward,
            duration: animDuration,
            child: widget.children[i],
          ),
      ],
    );
  }
}

class _TabTransitionLayer extends StatelessWidget {
  const _TabTransitionLayer({
    required this.active,
    required this.movingForward,
    required this.duration,
    required this.child,
  });

  final bool active;
  final bool movingForward;
  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final offsetX = active ? 0.0 : (movingForward ? -0.025 : 0.025);

    return IgnorePointer(
      ignoring: !active,
      child: TickerMode(
        enabled: active,
        child: ExcludeSemantics(
          excluding: !active,
          child: AnimatedOpacity(
            duration: duration,
            curve: Curves.easeOutCubic,
            opacity: active ? 1.0 : 0.0,
            child: AnimatedSlide(
              duration: duration,
              curve: Curves.easeOutCubic,
              offset: Offset(offsetX, 0.0),
              child: AnimatedScale(
                duration: duration,
                curve: Curves.easeOutCubic,
                scale: active ? 1.0 : 0.985,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
