import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class FigmaLoadingIndicator extends StatefulWidget {
  const FigmaLoadingIndicator({super.key});

  @override
  State<FigmaLoadingIndicator> createState() => FigmaLoadingIndicatorState();
}

class FigmaLoadingIndicatorState extends State<FigmaLoadingIndicator>
    with SingleTickerProviderStateMixin {
  static const _assetRoot = 'assets/figma';
  // Turunkan angka ini untuk mempercepat satu putaran penuh.
  static const _rotationDuration = Duration(milliseconds: 1000);
  late final AnimationController _controller;
  late final Animation<double> _turns;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _rotationDuration);
    _turns = CurvedAnimation(parent: _controller, curve: Curves.linear);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _turns,
      child: const RepaintBoundary(
        child: SizedBox(
          width: 65,
          height: 65,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _LoadingSvg(asset: '$_assetRoot/loading_ring.svg'),
              Positioned(
                left: 26.7,
                top: -2.3,
                child: _LoadingSvg(
                  asset: '$_assetRoot/loading_arc.svg',
                  width: 40.6,
                  height: 40.6,
                ),
              ),
              Positioned(
                left: 52.4,
                top: 32,
                child: _LoadingSvg(
                  asset: '$_assetRoot/loading_star_1.svg',
                  width: 12.76,
                  height: 12.53,
                ),
              ),
              Positioned(
                left: 59.1,
                top: 31,
                child: _LoadingSvg(
                  asset: '$_assetRoot/loading_star_2.svg',
                  width: 12.76,
                  height: 12.53,
                ),
              ),
              Positioned(
                left: 55.1,
                top: 33,
                child: _LoadingSvg(
                  asset: '$_assetRoot/loading_star_3.svg',
                  width: 12.76,
                  height: 12.53,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _LoadingSvg extends StatelessWidget {
  final String asset;
  final double? width;
  final double? height;

  const _LoadingSvg({required this.asset, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(asset, width: width, height: height);
  }
}
