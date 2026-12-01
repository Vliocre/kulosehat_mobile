import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class KuloPalette {
  static const mint = Color(0xFF00937F);
  static const mintLight = Color(0xC200937F);
  static const aqua = Color(0xFF00D0B4);
  static const teal = Color(0xFF03A79D);
  static const deepTeal = Color(0xFF024F40);
  static const ink = Color(0xFF00312A);
  static const softText = Color(0xFF686868);
}

class KuloAssets {
  static const root = 'assets/figma';
  static const profileAvatar = '$root/profile_avatar.png';
  static const authorAvatar = '$root/author_avatar.png';
  static const primaryArticle = '$root/article_primary.png';
  static const secondaryArticle = '$root/article_secondary.png';
  static const search = '$root/search.svg';
  static const categoryRing = '$root/category_ring.svg';
  static const moreCircle = '$root/more_circle.svg';
  static const moreArrow = '$root/more_arrow.svg';
  static const navHome = '$root/nav_home.svg';
  static const navHomeActive = '$root/nav_home_active.svg';
  static const navArticle = '$root/nav_article.svg';
  static const navArticleActive = '$root/nav_article_active.svg';
  static const navCalculator = '$root/nav_calculator.svg';
  static const navHealth = '$root/nav_health.svg';
}

class KuloHeader extends StatelessWidget {
  final String name;
  final bool showCategories;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<String>? onSearchSubmitted;
  final VoidCallback? onProfileTap;
  final ValueChanged<String>? onCategoryTap;

  const KuloHeader({
    super.key,
    required this.name,
    this.showCategories = false,
    this.searchController,
    this.onSearchChanged,
    this.onSearchSubmitted,
    this.onProfileTap,
    this.onCategoryTap,
  });

  static const _categories = ['Bayi', 'Remaja', 'Dewasa', 'Lansia'];
  static const _categoryIcons = {
    'Bayi': Icons.child_care_rounded,
    'Remaja': Icons.face_6_rounded,
    'Dewasa': Icons.person_rounded,
    'Lansia': Icons.elderly_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: topInset + 6,
        bottom: showCategories ? 10 : 22,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [KuloPalette.mintLight, KuloPalette.aqua],
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(55),
          bottomRight: Radius.circular(55),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 36),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Selamat pagi,',
                        style: TextStyle(fontSize: 13, color: Colors.black),
                      ),
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 20,
                          height: 1.18,
                          fontWeight: FontWeight.w700,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: onProfileTap,
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 37,
                    height: 37,
                    padding: const EdgeInsets.all(1),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white),
                    ),
                    child: const ClipOval(
                      child: Image(
                        image: AssetImage(KuloAssets.profileAvatar),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 46),
          Padding(
            padding: const EdgeInsets.only(left: 17, right: 16),
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(45),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x8063CDC5),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: TextField(
                controller: searchController,
                onChanged: onSearchChanged,
                onSubmitted: onSearchSubmitted,
                textInputAction: TextInputAction.search,
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: 'Cari....',
                  hintStyle: const TextStyle(
                    color: KuloPalette.softText,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  prefixIcon: Padding(
                    padding: const EdgeInsets.fromLTRB(25, 17, 20, 17),
                    child: SvgPicture.asset(KuloAssets.search),
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: 70),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: const EdgeInsets.only(top: 17, bottom: 16),
                ),
              ),
            ),
          ),
          if (showCategories) ...[
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.only(left: 36, right: 25),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: _categories
                    .map(
                      (label) => InkWell(
                        onTap: () => onCategoryTap?.call(label),
                        borderRadius: BorderRadius.circular(30),
                        child: SizedBox(
                          width: 61,
                          child: Column(
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0FFFB),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFD4F4EC),
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x18004F40),
                                      blurRadius: 8,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: ExcludeSemantics(
                                  child: Icon(
                                    _categoryIcons[label],
                                    key: ValueKey('category-icon-$label'),
                                    size: 28,
                                    color: KuloPalette.deepTeal,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                label,
                                style: const TextStyle(
                                  color: KuloPalette.ink,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 24),
            const _PagerDots(),
          ],
        ],
      ),
    );
  }
}

class _PagerDots extends StatelessWidget {
  const _PagerDots();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 18,
          height: 5,
          decoration: BoxDecoration(
            color: KuloPalette.teal,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        const SizedBox(width: 5),
        const CircleAvatar(radius: 2.5, backgroundColor: Color(0xFFB7EDE7)),
        const SizedBox(width: 5),
        const CircleAvatar(radius: 2.5, backgroundColor: Color(0xFFB7EDE7)),
      ],
    );
  }
}

class KuloArticleCard extends StatelessWidget {
  final String title;
  final String category;
  final String author;
  final String timeLabel;
  final String fallbackAsset;
  final String imageUrl;
  final VoidCallback? onTap;

  const KuloArticleCard({
    super.key,
    required this.title,
    required this.category,
    required this.author,
    required this.timeLabel,
    required this.fallbackAsset,
    this.imageUrl = '',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 146,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _articleImage(),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.transparent, KuloPalette.ink],
                    stops: [0.36, 1],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
              Positioned(
                left: 8,
                top: 8,
                child: _MetaPill(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const ClipOval(
                        child: Image(
                          image: AssetImage(KuloAssets.authorAvatar),
                          width: 20,
                          height: 20,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        author,
                        style: const TextStyle(
                          color: Color(0xFFB4FFCB),
                          fontSize: 8,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 12,
                top: 8,
                child: _MetaPill(
                  compact: true,
                  child: Text(
                    timeLabel,
                    style: const TextStyle(
                      color: Color(0xFFB4FFCB),
                      fontSize: 8,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 11,
                right: 8,
                bottom: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 67,
                      height: 15,
                      padding: const EdgeInsets.symmetric(horizontal: 9),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFF01A49A),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        category.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          height: 1,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        height: 1.18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _articleImage() {
    final fallback = fallbackAsset.isEmpty
        ? const ColoredBox(
            color: Color(0xFF9BCDC4),
            child: Center(
              child: Icon(
                Icons.article_outlined,
                size: 44,
                color: Colors.white,
              ),
            ),
          )
        : Image.asset(fallbackAsset, fit: BoxFit.cover);
    if (imageUrl.isEmpty) {
      return fallback;
    }
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback,
    );
  }
}

class _MetaPill extends StatelessWidget {
  final Widget child;
  final bool compact;

  const _MetaPill({required this.child, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: compact ? 16 : 25,
      padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: KuloPalette.deepTeal,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: KuloPalette.deepTeal, width: .5),
      ),
      child: child,
    );
  }
}

/// Matches the BMI panel: a 426px rounded shape cropped to a 393px screen.
class KuloBottomPanel extends StatelessWidget {
  final Widget child;
  const KuloBottomPanel({super.key, required this.child});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: KuloPalette.mint,
    child: ClipPath(clipper: const KuloBottomPanelClipper(), child: child),
  );
}

class KuloBottomPanelClipper extends CustomClipper<Path> {
  const KuloBottomPanelClipper();

  @override
  Path getClip(Size size) {
    final scale = (size.width / 393).clamp(0.0, 1.5);
    return Path()..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          -14 * scale,
          -102 * scale,
          size.width + 19 * scale,
          size.height,
        ),
        Radius.circular(102 * scale),
      ),
    );
  }

  @override
  bool shouldReclip(KuloBottomPanelClipper oldClipper) => false;
}

class KuloBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const KuloBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
  }) : assert(currentIndex >= 0 && currentIndex < 4);

  static const _labels = ['Dashboard', 'Artikel', 'BMI', 'Keluhan'];
  // One 393 × 56 design canvas for every tab, matching the BMI navigation.
  static const _left = [59.0, 122.0, 187.0, 250.0];
  static const _iconSizes = [
    Size(23, 23.28),
    Size(25, 22),
    Size(22, 22),
    Size(22, 22),
  ];

  String _assetFor(int index, bool active) => switch (index) {
    0 => active ? KuloAssets.navHomeActive : KuloAssets.navHome,
    1 => active ? KuloAssets.navArticleActive : KuloAssets.navArticle,
    2 => active ? 'assets/figma/bmi_nav_calc.svg' : KuloAssets.navCalculator,
    _ => KuloAssets.navHealth,
  };

  @override
  Widget build(BuildContext context) {
    final motionDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 240);
    return ColoredBox(
      color: KuloPalette.mint,
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = (constraints.maxWidth / 393).clamp(0.0, 1.5);
            return SizedBox(
              width: constraints.maxWidth,
              height: 56 * scale,
              child: FittedBox(
                child: SizedBox(
                  width: 393,
                  height: 56,
                  child: Stack(
                    children: [
                      AnimatedPositioned(
                        duration: motionDuration,
                        curve: Curves.easeOutCubic,
                        left: _left[currentIndex],
                        top: 8,
                        width: 88,
                        height: 34,
                        child: const DecoratedBox(
                          key: ValueKey('bottom-nav-active'),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.all(Radius.circular(23)),
                          ),
                        ),
                      ),
                      ...List.generate(4, (index) {
                        final active = currentIndex == index;
                        final size = active
                            ? const Size(15, 15)
                            : _iconSizes[index];
                        return AnimatedPositioned(
                          duration: motionDuration,
                          curve: Curves.easeOutCubic,
                          left: _left[index] + (index > currentIndex ? 40 : 0),
                          top: active ? 8 : 1,
                          width: active ? 88 : 48,
                          height: active ? 34 : 48,
                          child: Semantics(
                            selected: active,
                            button: true,
                            label: _labels[index],
                            child: _NavigationPress(
                              tapKey: ValueKey('bottom-nav-$index'),
                              onTap: () => onTap(index),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.transparent,
                                  borderRadius: BorderRadius.circular(23),
                                ),
                                child: Stack(
                                  children: [
                                    AnimatedPositioned(
                                      duration: motionDuration,
                                      curve: Curves.easeOutCubic,
                                      left: active ? 12 : (48 - size.width) / 2,
                                      top: active ? 10 : (48 - size.height) / 2,
                                      width: size.width,
                                      height: size.height,
                                      child: SvgPicture.asset(
                                        _assetFor(index, active),
                                        colorFilter: active && index != 3
                                            ? null
                                            : ColorFilter.mode(
                                                active
                                                    ? const Color(0xFF035C5A)
                                                    : Colors.white,
                                                BlendMode.srcIn,
                                              ),
                                      ),
                                    ),
                                    if (active)
                                      Positioned(
                                        left: index == 2 ? 46 : 33,
                                        right: 5,
                                        top: 12,
                                        child: Text(
                                          _labels[index],
                                          maxLines: 1,
                                          style: const TextStyle(
                                            fontFamily: 'Inter',
                                            height: 1.2,
                                            color: Color(0xFF035C5A),
                                            fontSize: 8,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _NavigationPress extends StatefulWidget {
  final Key tapKey;
  final VoidCallback onTap;
  final Widget child;
  const _NavigationPress({
    required this.tapKey,
    required this.onTap,
    required this.child,
  });

  @override
  State<_NavigationPress> createState() => _NavigationPressState();
}

class _NavigationPressState extends State<_NavigationPress> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedScale(
      scale: _pressed && !reducedMotion ? .9 : 1,
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 110),
      curve: Curves.easeOutCubic,
      child: InkWell(
        key: widget.tapKey,
        onTap: widget.onTap,
        onHighlightChanged: (pressed) => setState(() => _pressed = pressed),
        borderRadius: BorderRadius.circular(23),
        child: widget.child,
      ),
    );
  }
}
