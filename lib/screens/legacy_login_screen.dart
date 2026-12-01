import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/figma_loading_indicator.dart';

class LegacyLoginScreen extends StatefulWidget {
  const LegacyLoginScreen({super.key});

  @override
  State<LegacyLoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LegacyLoginScreen>
    with SingleTickerProviderStateMixin {
  static const _assetRoot = 'assets/figma';
  static const _motionDuration = Duration(milliseconds: 600);

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController registerNameController = TextEditingController();
  final TextEditingController registerEmailController = TextEditingController();
  final TextEditingController registerPasswordController =
      TextEditingController();
  final TextEditingController registerConfirmController =
      TextEditingController();
  late final AnimationController _authModeController;
  bool obscurePassword = true;
  bool obscureRegisterPassword = true;
  bool obscureRegisterConfirm = true;

  @override
  void initState() {
    super.initState();
    _authModeController = AnimationController(
      vsync: this,
      duration: _motionDuration,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.black,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: Colors.white,
        body: GestureDetector(
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: 393,
                    height: 852,
                    child: AnimatedBuilder(
                      animation: _authModeController,
                      builder: (context, _) {
                        final progress = _authModeController.value;
                        return Stack(
                          clipBehavior: Clip.hardEdge,
                          children: [
                            _background(),
                            _loginPanel(progress),
                            _registerPanel(progress),
                            _loginForm(auth, progress),
                            _registerForm(auth, progress),
                            _socialButtons(progress),
                            _authModeArrows(progress),
                            if (auth.isLoading)
                              const Positioned.fill(
                                child: _AuthLoadingOverlay(),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _background() {
    return Positioned(
      left: -311,
      top: -81,
      child: RepaintBoundary(
        child: SvgPicture.asset('$_assetRoot/login_background.svg'),
      ),
    );
  }

  Widget _loginPanel(double progress) {
    return Positioned(
      left: 15,
      top: 126,
      child: Transform.translate(
        offset: Offset(0, -529 * progress),
        child: RepaintBoundary(
          child: SizedBox(
            width: 364,
            height: 591,
            child: Align(
              alignment: Alignment.topCenter,
              child: SvgPicture.asset('$_assetRoot/login_panel.svg'),
            ),
          ),
        ),
      ),
    );
  }

  Widget _registerPanel(double progress) {
    return Positioned(
      left: 15,
      top: 151,
      child: Transform.translate(
        offset: Offset(0, 546 * (1 - progress)),
        child: RepaintBoundary(
          child: Transform.rotate(
            angle: math.pi,
            child: SizedBox(
              width: 364,
              height: 591,
              child: Align(
                alignment: Alignment.topCenter,
                child: SvgPicture.asset('$_assetRoot/login_panel_reverse.svg'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _loginForm(AuthProvider auth, double progress) {
    return Transform.translate(
      offset: Offset(0, -529 * progress),
      child: RepaintBoundary(
        child: Stack(
          children: [
            const Positioned(
              left: 100,
              top: 167,
              child: Text(
                'Selamat Datang!',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Positioned(
              left: 85,
              top: 237,
              width: 224,
              height: 48,
              child: _DesignTextField(
                controller: emailController,
                hintText: 'Email',
                keyboardType: TextInputType.emailAddress,
                suffixAsset: '$_assetRoot/login_email.svg',
                textInputAction: TextInputAction.next,
              ),
            ),
            Positioned(
              left: 85,
              top: 285,
              child: SvgPicture.asset('$_assetRoot/login_line.svg'),
            ),
            Positioned(
              left: 85,
              top: 305,
              width: 224,
              height: 48,
              child: _DesignTextField(
                controller: passwordController,
                hintText: 'Kata sandi',
                obscureText: obscurePassword,
                suffixAsset: '$_assetRoot/login_lock.svg',
                textInputAction: TextInputAction.done,
                onSuffixTap: () =>
                    setState(() => obscurePassword = !obscurePassword),
                onSubmitted: (_) => _submitLogin(),
              ),
            ),
            Positioned(
              left: 85,
              top: 353,
              child: SvgPicture.asset('$_assetRoot/login_line.svg'),
            ),
            Positioned(
              left: 76,
              top: 374,
              child: TextButton(
                onPressed: _showResetMessage,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF7E7E7E),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Lupa kata sandi?',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                ),
              ),
            ),
            Positioned(
              left: 76,
              top: 400,
              child: TextButton(
                onPressed: _showGuestMessage,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF7E7E7E),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Gunakan akun tamu',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                ),
              ),
            ),
            Positioned(
              left: 186,
              top: 494,
              width: 123,
              height: 34,
              child: Material(
                color: Colors.transparent,
                child: Ink(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00F2D0), Color(0xFF00FFDC)],
                    ),
                    borderRadius: BorderRadius.circular(19),
                  ),
                  child: InkWell(
                    onTap: auth.isLoading ? null : _submitLogin,
                    borderRadius: BorderRadius.circular(19),
                    child: const Center(
                      child: Text(
                        'Masuk',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _registerForm(AuthProvider auth, double progress) {
    return Transform.translate(
      offset: Offset(0, 604 * (1 - progress)),
      child: RepaintBoundary(
        child: Stack(
          children: [
            const Positioned(
              left: 89,
              top: 276,
              child: Text(
                'Daftar',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Positioned(
              left: 89,
              top: 351,
              width: 224,
              height: 48,
              child: _DesignTextField(
                controller: registerNameController,
                hintText: 'Nama Pengguna',
                keyboardType: TextInputType.name,
                suffixAsset: '$_assetRoot/login_profile.svg',
                textInputAction: TextInputAction.next,
              ),
            ),
            Positioned(
              left: 89,
              top: 399,
              child: SvgPicture.asset('$_assetRoot/login_line.svg'),
            ),
            Positioned(
              left: 89,
              top: 419,
              width: 224,
              height: 48,
              child: _DesignTextField(
                controller: registerEmailController,
                hintText: 'Email',
                keyboardType: TextInputType.emailAddress,
                suffixAsset: '$_assetRoot/login_email.svg',
                textInputAction: TextInputAction.next,
              ),
            ),
            Positioned(
              left: 89,
              top: 467,
              child: SvgPicture.asset('$_assetRoot/login_line.svg'),
            ),
            Positioned(
              left: 89,
              top: 487,
              width: 224,
              height: 48,
              child: _DesignTextField(
                controller: registerPasswordController,
                hintText: 'Kata sandi',
                obscureText: obscureRegisterPassword,
                suffixAsset: '$_assetRoot/login_lock.svg',
                textInputAction: TextInputAction.next,
                onSuffixTap: () => setState(
                  () => obscureRegisterPassword = !obscureRegisterPassword,
                ),
              ),
            ),
            Positioned(
              left: 89,
              top: 535,
              child: SvgPicture.asset('$_assetRoot/login_line.svg'),
            ),
            Positioned(
              left: 89,
              top: 555,
              width: 224,
              height: 48,
              child: _DesignTextField(
                controller: registerConfirmController,
                hintText: 'Konfirmasi kata sandi',
                obscureText: obscureRegisterConfirm,
                suffixAsset: '$_assetRoot/login_lock.svg',
                textInputAction: TextInputAction.done,
                onSuffixTap: () => setState(
                  () => obscureRegisterConfirm = !obscureRegisterConfirm,
                ),
                onSubmitted: (_) => _submitRegister(),
              ),
            ),
            Positioned(
              left: 89,
              top: 603,
              child: SvgPicture.asset('$_assetRoot/login_line.svg'),
            ),
            Positioned(
              left: 192,
              top: 641,
              width: 123,
              height: 34,
              child: Material(
                color: Colors.transparent,
                child: Ink(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00F2D0), Color(0xFF00FFDC)],
                    ),
                    borderRadius: BorderRadius.circular(19),
                  ),
                  child: InkWell(
                    onTap: auth.isLoading ? null : _submitRegister,
                    borderRadius: BorderRadius.circular(19),
                    child: Center(
                      child: Text(
                        progress == 0 ? '' : 'Masuk',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _socialButtons(double progress) {
    return Stack(
      children: [
        Positioned(
          left: 38,
          top: 627,
          child: Transform.translate(
            offset: Offset(64 * progress, -516 * progress),
            child: RepaintBoundary(
              child: _SocialButton(
                asset: '$_assetRoot/login_google_color.svg',
                alternateAsset: '$_assetRoot/login_google_light.svg',
                progress: progress,
                onTap: _submitGoogle,
              ),
            ),
          ),
        ),
        Positioned(
          left: 133,
          top: 667,
          child: Transform.translate(
            offset: Offset(64 * progress, -516 * progress),
            child: RepaintBoundary(
              child: _SocialButton(
                asset: '$_assetRoot/login_facebook_color.svg',
                alternateAsset: '$_assetRoot/login_facebook_light.svg',
                progress: progress,
                onTap: () => _showUnavailable('Facebook'),
              ),
            ),
          ),
        ),
        Positioned(
          left: 228,
          top: 705,
          child: Transform.translate(
            offset: Offset(64 * progress, -516 * progress),
            child: RepaintBoundary(
              child: _SocialButton(
                asset: '$_assetRoot/login_x.svg',
                alternateAsset: '$_assetRoot/login_x_light.svg',
                progress: progress,
                onTap: () => _showUnavailable('X'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _authModeArrows(double progress) {
    return Stack(
      children: [
        Positioned(
          left: 327,
          top: 648,
          child: Transform.translate(
            offset: Offset(0, -529 * progress),
            child: Transform.rotate(
              angle: math.pi * progress,
              child: RepaintBoundary(
                child: _CircleArrow(
                  key: const ValueKey('auth-mode-toggle'),
                  onTap: _toggleAuthMode,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 27,
          top: 725,
          child: Transform.translate(
            offset: Offset(0, -546 * progress),
            child: Transform.rotate(
              angle: math.pi * progress,
              child: RepaintBoundary(
                child: _CircleArrow(
                  onTap: _toggleAuthMode,
                  circleAsset: 'assets/figma/login_circle_button_teal.svg',
                  alternateCircleAsset: 'assets/figma/login_circle_button.svg',
                  progress: progress,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _submitLogin() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final ok = await auth.loginWithEmail(
      emailController.text.trim(),
      passwordController.text,
    );
    if (!mounted) return;
    if (ok) {
      if (navigator.canPop()) navigator.pop();
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text(auth.errorMessage ?? 'Login gagal.')),
    );
  }

  Future<void> _submitGoogle() async {
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final ok = await auth.loginWithGoogle();
    if (!mounted) return;
    if (ok) {
      if (navigator.canPop()) navigator.pop();
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text(auth.errorMessage ?? 'Login Google gagal.')),
    );
  }

  Future<void> _submitRegister() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final name = registerNameController.text.trim();
    final email = registerEmailController.text.trim();
    final password = registerPasswordController.text;
    final confirm = registerConfirmController.text;
    final messenger = ScaffoldMessenger.of(context);
    if (name.isEmpty || email.isEmpty || password.isEmpty || confirm.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Semua data pendaftaran wajib diisi.')),
      );
      return;
    }
    if (password != confirm) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Konfirmasi kata sandi tidak sama.')),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    final ok = await auth.registerWithEmail(name, email, password, confirm);
    if (!mounted) return;
    if (ok) {
      if (navigator.canPop()) navigator.pop();
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text(auth.errorMessage ?? 'Pendaftaran gagal.')),
    );
  }

  void _toggleAuthMode() {
    if (_authModeController.isAnimating) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final showRegister = _authModeController.value < .5;
    if (showRegister && registerEmailController.text.isEmpty) {
      registerEmailController.text = emailController.text;
    }
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final target = showRegister ? 1.0 : 0.0;
    if (reduceMotion) {
      _authModeController.value = target;
      return;
    }
    _authModeController.animateTo(
      target,
      duration: _motionDuration,
      curve: Curves.easeIn,
    );
  }

  void _showResetMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Hubungi admin untuk reset kata sandi.')),
    );
  }

  void _showGuestMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Mode akun tamu belum tersedia.')),
    );
  }

  void _showUnavailable(String provider) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Login $provider belum tersedia.')));
  }

  @override
  void dispose() {
    _authModeController.dispose();
    emailController.dispose();
    passwordController.dispose();
    registerNameController.dispose();
    registerEmailController.dispose();
    registerPasswordController.dispose();
    registerConfirmController.dispose();
    super.dispose();
  }
}

class _AuthLoadingOverlay extends StatelessWidget {
  const _AuthLoadingOverlay();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0x82000000),
      child: Stack(
        children: [
          Positioned(
            left: 166,
            top: 334,
            child: FigmaLoadingIndicator(key: ValueKey('auth-loading')),
          ),
        ],
      ),
    );
  }
}

class _DesignTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final String suffixAsset;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final VoidCallback? onSuffixTap;
  final ValueChanged<String>? onSubmitted;

  const _DesignTextField({
    required this.controller,
    required this.hintText,
    required this.suffixAsset,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.onSuffixTap,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final icon = Center(child: SvgPicture.asset(suffixAsset));
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      onSubmitted: onSubmitted,
      cursorColor: const Color(0xFF00CDB2),
      style: const TextStyle(
        color: Color(0xFF333333),
        fontSize: 13,
        fontWeight: FontWeight.w400,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(
          color: Color(0xFF7E7E7E),
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
        filled: false,
        isDense: true,
        contentPadding: const EdgeInsets.only(top: 14, bottom: 10),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        suffixIconConstraints: const BoxConstraints(
          minWidth: 20,
          maxWidth: 20,
          minHeight: 20,
          maxHeight: 20,
        ),
        suffixIcon: onSuffixTap == null
            ? icon
            : GestureDetector(onTap: onSuffixTap, child: icon),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String asset;
  final String alternateAsset;
  final double progress;
  final VoidCallback onTap;

  const _SocialButton({
    required this.asset,
    required this.alternateAsset,
    required this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: SizedBox(
        width: 45,
        height: 45,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Opacity(opacity: 1 - progress, child: SvgPicture.asset(asset)),
            Opacity(opacity: progress, child: SvgPicture.asset(alternateAsset)),
          ],
        ),
      ),
    );
  }
}

class _CircleArrow extends StatelessWidget {
  final VoidCallback onTap;
  final String circleAsset;
  final String? alternateCircleAsset;
  final double progress;

  const _CircleArrow({
    super.key,
    required this.onTap,
    this.circleAsset = 'assets/figma/login_circle_button.svg',
    this.alternateCircleAsset,
    this.progress = 0,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: SizedBox(
        width: 42,
        height: 42,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: 1 - progress,
              child: SvgPicture.asset(circleAsset),
            ),
            if (alternateCircleAsset != null)
              Opacity(
                opacity: progress,
                child: SvgPicture.asset(alternateCircleAsset!),
              ),
            SvgPicture.asset('assets/figma/login_arrow.svg'),
          ],
        ),
      ),
    );
  }
}
