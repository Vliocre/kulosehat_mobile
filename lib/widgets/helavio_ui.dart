import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

const helavioTeal = Color(0xFF0F796B);
String helavioAsset(String name, [String extension = 'svg']) =>
    'assets/figma/helavio_$name.$extension';

Widget helavioSvg(String name) => SvgPicture.asset(helavioAsset(name));
Widget helavioAt(
  double x,
  double y,
  double width,
  double height,
  Widget child,
) => Positioned(left: x, top: y, width: width, height: height, child: child);

Widget helavioText(
  String text,
  double size, {
  Color color = Colors.black,
  FontWeight weight = FontWeight.w500,
  int? lines,
  String family = 'Inter',
}) => Text(
  text,
  maxLines: lines,
  overflow: lines == null ? null : TextOverflow.ellipsis,
  style: TextStyle(
    fontFamily: family,
    fontSize: size,
    height: 1.2,
    color: color,
    fontWeight: weight,
    fontVariations: [FontVariation('wght', weight.value.toDouble())],
  ),
);

Future<void> showHelavioUnavailable(BuildContext context, String feature) =>
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(feature),
        content: const Text(
          'Fitur ini belum tersedia. Layanan backend belum terhubung.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );

/// Shared five-item navigation for all Helavio main tabs.
class HelavioHomeNavigation extends StatelessWidget {
  final ValueChanged<int> onTap;
  final int currentIndex;
  const HelavioHomeNavigation({
    super.key,
    required this.onTap,
    this.currentIndex = 0,
  }) : assert(currentIndex >= -1 && currentIndex < 5);

  Widget _tabIcon(String asset, int index) => SvgPicture.asset(
    helavioAsset(asset),
    colorFilter: ColorFilter.mode(
      currentIndex == index ? helavioTeal : const Color(0xFF828282),
      BlendMode.srcIn,
    ),
  );

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final scale = constraints.maxWidth / 393;
        return SizedBox(
          height: 87 * scale,
          child: FittedBox(
            child: SizedBox(
              width: 393,
              height: 87,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: -9,
                    right: -11,
                    top: 24,
                    bottom: -6,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x40000000),
                            blurRadius: 12.1,
                            offset: Offset(0, -3),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (currentIndex >= 0)
                    AnimatedPositioned(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      left: const [
                        20.0,
                        91.0,
                        169.0,
                        248.0,
                        319.0,
                      ][currentIndex],
                      top: 24,
                      width: 55,
                      height: 9,
                      child: helavioSvg('rectangle79'),
                    ),
                  helavioAt(37, 38, 22, 22, _tabIcon('vector2', 0)),
                  helavioAt(106, 38, 25, 22, _tabIcon('vector', 1)),
                  helavioAt(265, 38, 22, 22, _tabIcon('vector1', 3)),
                  helavioAt(
                    332,
                    35,
                    28,
                    28,
                    _tabIcon('iconamoon_profile_fill', 4),
                  ),
                  // Native equivalent of the SVG filter (sigma 5.15, spread 1).
                  helavioAt(
                    169,
                    0,
                    55,
                    55,
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x40000000),
                            blurRadius: 8.054,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                  ),
                  helavioAt(157.7, -11.3, 77.6, 77.6, helavioSvg('ellipse36')),
                  helavioAt(169, 0, 55, 55, helavioSvg('ellipse37')),
                  helavioAt(174, 5, 45, 45, helavioSvg('ellipse38')),
                  helavioAt(182, 12, 30, 30, helavioSvg('mdi_face_woman')),
                  for (final item in [
                    (0, 20.0, 'Home'),
                    (1, 91.0, 'Artikel'),
                    (2, 169.0, 'Alice AI'),
                    (3, 248.0, 'BMI'),
                    (4, 319.0, 'Akun'),
                  ]) ...[
                    helavioAt(
                      item.$2,
                      item.$1 == 2 ? 60 : 65,
                      55,
                      14,
                      Center(
                        child: helavioText(
                          item.$3,
                          10,
                          family: '42dot Sans',
                          weight: FontWeight.w400,
                          color: item.$1 == currentIndex || item.$1 == 2
                              ? helavioTeal
                              : const Color(0xFF828282),
                        ),
                      ),
                    ),
                    helavioAt(
                      item.$2,
                      item.$1 == 2 ? 0 : 24,
                      55,
                      item.$1 == 2 ? 80 : 63,
                      Semantics(
                        button: true,
                        label: item.$3,
                        selected: item.$1 == currentIndex,
                        child: InkWell(
                          key: ValueKey('helavio-nav-${item.$1}'),
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => onTap(item.$1),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
