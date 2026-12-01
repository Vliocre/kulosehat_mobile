import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'login_screen.dart';

class LandingPage extends StatefulWidget {
  final VoidCallback? onFinished;

  const LandingPage({super.key, this.onFinished});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 650));
      if (!mounted) return;
      await _controller.forward();
      if (mounted) widget.onFinished?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          ClipRect(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final progress = _controller.value;
                    final dropProgress = Curves.easeOutCubic.transform(
                      ((progress - .04) / .34).clamp(0.0, 1.0),
                    );
                    final growProgress = Curves.easeInOutCubic.transform(
                      ((progress - .38) / .44).clamp(0.0, 1.0),
                    );
                    final centerY = _lerp(
                      -30,
                      constraints.maxHeight / 2,
                      dropProgress,
                    );
                    final scale = _lerp(60 / 1015, 1, growProgress);

                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        const ColoredBox(color: Colors.white),
                        Positioned(
                          left: constraints.maxWidth / 2 - 507.5,
                          top: centerY - 507.5,
                          child: Transform.scale(
                            scale: scale,
                            child: SvgPicture.asset(
                              'assets/figma/login_background.svg',
                              key: const ValueKey('splash-ball'),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          const Offstage(offstage: true, child: LoginScreen()),
        ],
      ),
    );
  }

  double _lerp(double begin, double end, double progress) {
    return begin + (end - begin) * progress;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
