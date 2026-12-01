import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/figma_loading_indicator.dart';
import '../widgets/helavio_customer_service.dart';
import '../widgets/helavio_feature_icon.dart';
import '../widgets/helavio_welcome_hero.dart';
import '../widgets/turnstile_captcha_widget.dart';
import 'bmi_calculator_screen.dart';
import 'explore_screen.dart';

/// Figma 179:129 (welcome), 2072:227 (login), 2072:286 (loading).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const _teal = Color(0xFF0F796B);
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _confirm = TextEditingController();
  final _form = GlobalKey<FormState>();
  final _turnstileController = TurnstileCaptchaController();
  bool _sheet = false, _register = false, _obscure = true, _away = false;
  bool _captchaRequired = false;
  bool _captchaLoading = false;
  String? _captchaWidgetUrl;
  String? _turnstileToken;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ensureCaptchaConfig();
  }

  Future<void> _ensureCaptchaConfig({bool force = false}) async {
    if (_captchaLoading) return;
    if (!force && _captchaRequired && _captchaWidgetUrl != null) return;
    if (mounted) {
      setState(() => _captchaLoading = true);
    }
    final config = await context.read<AuthProvider>().fetchCaptchaConfig();
    if (!mounted) return;
    final enabled = config['enabled'] == true;
    final rawUrl = config['widget_url']?.toString() ?? '';
    final normalized = ApiService.resolveApiMediaUrl(rawUrl);
    setState(() {
      _captchaLoading = false;
      _captchaRequired = enabled;
      _captchaWidgetUrl = enabled
          ? (normalized.isNotEmpty
                ? normalized
                : '${ApiService.webBaseUrl}/captcha/turnstile')
          : null;
    });
  }

  void _openLogin() {
    setState(() {
      _sheet = true;
      _error = null;
    });
    if (_register && !_captchaRequired) {
      _ensureCaptchaConfig(force: true);
    }
  }
  void _close() {
    if (context.read<AuthProvider>().isLoading) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _sheet = false);
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading || !(_form.currentState?.validate() ?? false)) return;
    if (_register &&
        _captchaRequired &&
        (_turnstileToken == null || _turnstileToken!.isEmpty)) {
      setState(
        () => _error = 'Selesaikan verifikasi keamanan terlebih dahulu.',
      );
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _error = null);
    final navigator = Navigator.of(context);
    final ok = _register
        ? await auth.registerWithEmail(
            _name.text.trim(),
            _email.text.trim(),
            _password.text,
            _confirm.text,
            turnstileToken: _turnstileToken,
          )
        : await auth.loginWithEmail(_email.text.trim(), _password.text);
    if (!mounted) return;
    if (ok) {
      if (navigator.canPop()) navigator.pop();
    } else {
      final msg = auth.errorMessage ?? 'Silakan coba lagi.';
      final serverNeedsCaptcha = msg.toLowerCase().contains('captcha');
      if ((_register && _captchaRequired) || serverNeedsCaptcha) {
        _turnstileToken = null;
        _turnstileController.reset();
      }
      setState(() {
        if (serverNeedsCaptcha) {
          _captchaRequired = true;
          _captchaWidgetUrl ??= '${ApiService.webBaseUrl}/captcha/turnstile';
        }
        _error = msg;
      });
    }
  }

  Future<void> _visit(
    Widget screen,
    String title, {
    bool ownHeader = false,
  }) async {
    setState(() => _away = true);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ownHeader
            ? screen
            : Scaffold(
                appBar: AppBar(title: Text(title), foregroundColor: _teal),
                body: screen,
              ),
      ),
    );
    if (mounted) setState(() => _away = false);
  }

  Future<void> _google() async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading) return;
    setState(() => _error = null);
    final navigator = Navigator.of(context);
    final ok = await auth.loginWithGoogle();
    if (!mounted) return;
    if (ok) {
      if (navigator.canPop()) navigator.pop();
    } else {
      setState(() => _error = auth.errorMessage ?? 'Login Google gagal.');
    }
  }

  Future<void> _contact() async {
    setState(() => _away = true);
    await showHelavioCustomerService(context);
    if (mounted) setState(() => _away = false);
  }

  void _menu(int index) {
    switch (index) {
      case 0:
        showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Panduan Helavio'),
            content: const Text(
              'Baca artikel kesehatan atau gunakan kalkulator BMI melalui Fast Menu. Masuk untuk mengakses akun dan fitur personalmu.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        );
      case 1:
        _visit(const ExploreScreen(), 'Artikel', ownHeader: true);
      case 2:
        _visit(const BmiCalculatorScreen(), 'Kalkulator BMI');
      case 3:
        _openLogin();
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().isLoading;
    return PopScope(
      canPop: !_sheet && !busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          backgroundColor: const Color(0xFF0B6357),
          body: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: const Color(0xFFF4F8F7),
                    child: LayoutBuilder(
                      builder: (context, box) {
                        // Fit content without scrolling, but paint the background
                        // independently across the viewport to avoid letterboxing.
                        final scale = math.min(
                          box.maxWidth / 393,
                          box.maxHeight / 852,
                        );
                        return Stack(
                          children: [
                            Positioned(
                              key: const ValueKey('login-edge-background'),
                              left: -33 * scale,
                              top: -94 * scale,
                              width: box.maxWidth + 66 * scale,
                              height: 510 * scale,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF0B6357),
                                      Color(0xFF0F796B),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    155 * scale,
                                  ),
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: FittedBox(
                                  key: const ValueKey('login-fixed-canvas'),
                                  fit: BoxFit.contain,
                                  child: SizedBox(
                                    width: 393,
                                    height: 852,
                                    child: _welcome(852),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                if (_sheet) ...[
                  Positioned.fill(
                    child: ModalBarrier(
                      color: Colors.black54,
                      dismissible: !busy,
                      onDismiss: _close,
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.viewInsetsOf(context).bottom,
                      ),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 1, end: 0),
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        child: _loginSheet(busy),
                        builder: (context, value, child) =>
                            FractionalTranslation(
                              translation: Offset(0, value),
                              child: child,
                            ),
                      ),
                    ),
                  ),
                ],
                if (busy)
                  Positioned.fill(
                    child: Stack(
                      children: [
                        ModalBarrier(
                          color: Color(0x80000000),
                          dismissible: false,
                        ),
                        Center(
                          child: Semantics(
                            label: 'Sedang masuk',
                            child: FigmaLoadingIndicator(
                              key: ValueKey('auth-loading'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _welcome(double height) {
    Widget at(double x, double y, double w, double h, Widget child) =>
        Positioned(left: x, top: y, width: w, height: h, child: child);
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        at(
          24,
          15,
          66,
          44,
          Semantics(
            label: 'Bahasa Indonesia',
            button: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(19),
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Bahasa Indonesia sedang digunakan.'),
                ),
              ),
              child: Center(
                child: Container(
                  height: 33,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD9D9D9),
                    borderRadius: BorderRadius.circular(19),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ClipOval(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: Column(
                            children: [
                              Expanded(child: Container(color: Colors.red)),
                              Expanded(child: Container(color: Colors.white)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'ID',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        at(
          140,
          27,
          114,
          26,
          const Center(
            child: Text(
              'Helavio',
              style: TextStyle(
                fontFamily: 'Tilt Warp',
                fontSize: 16,
                color: Colors.white,
              ),
            ),
          ),
        ),
        at(
          317,
          16,
          76,
          44,
          Semantics(
            button: true,
            label: 'Kontak Kami',
            child: InkWell(
              onTap: _contact,
              child: Center(
                child: Container(
                  height: 26,
                  decoration: BoxDecoration(
                    color: _teal,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.headset_mic_outlined,
                        size: 20,
                        color: Colors.white,
                      ),
                      SizedBox(width: 7),
                      Text(
                        'Kontak\nKami',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        at(
          30,
          136,
          333,
          58,
          const Column(
            children: [
              Text(
                'Halo, teman sehat!',
                style: TextStyle(
                  fontFamily: 'Tilt Warp',
                  fontSize: 23,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Langkah kecil, hidup lebih sehat.',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        at(12, 211, 369, 326, HelavioWelcomeHero(active: !_sheet && !_away)),
        at(
          100,
          height - 266,
          193,
          24,
          const Center(
            child: Text(
              'Fast Menu',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0C5E54),
              ),
            ),
          ),
        ),
        for (var i = 0; i < 4; i++)
          at(
            19 + i * 95.5,
            height - 235,
            76,
            88,
            Semantics(
              button: true,
              label: ['Panduan', 'Artikel', 'BMI', 'Langganan'][i],
              child: InkWell(
                key: ValueKey('fast-menu-$i'),
                onTap: () => _menu(i),
                borderRadius: BorderRadius.circular(14),
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    SizedBox(
                      width: 46,
                      height: 46,
                      child: FittedBox(
                        child: HelavioFeatureIcon(
                          index: i,
                          icon: [
                            Icons.menu_book_rounded,
                            Icons.article_rounded,
                            Icons.calculate_rounded,
                            Icons.workspace_premium_rounded,
                          ][i],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      ['Panduan', 'Artikel', 'BMI', 'Langganan'][i],
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9,
                        height: 1.2,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        at(
          48,
          height - 120,
          305,
          47,
          FilledButton(
            key: const ValueKey('welcome-login'),
            onPressed: _openLogin,
            style: FilledButton.styleFrom(
              backgroundColor: _teal,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            child: const Text(
              'Login',
              style: TextStyle(fontFamily: 'Tilt Warp', fontSize: 20),
            ),
          ),
        ),
      ],
    );
  }

  Widget _loginSheet(bool busy) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: math.max(
        100,
        MediaQuery.sizeOf(context).height -
            MediaQuery.viewInsetsOf(context).bottom -
            MediaQuery.paddingOf(context).top,
      ),
    ),
    child: Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 12),
        child: Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCECECE),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 48,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF0F6055),
                          ),
                          onPressed: busy ? null : _close,
                          child: const Text('Batalkan'),
                        ),
                      ),
                      Text(
                        _register ? 'Daftar' : 'Login',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF0F6055),
                          ),
                          onPressed: busy
                              ? null
                              : () {
                                  setState(() {
                                    _register = !_register;
                                    _error = null;
                                    _turnstileToken = null;
                                    _form.currentState?.reset();
                                  });
                                  if (_register) {
                                    _ensureCaptchaConfig(force: !_captchaRequired);
                                  }
                                },
                          child: Text(_register ? 'Login' : 'Daftar'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                if (_register) ...[
                  _field(
                    _name,
                    'Nama',
                    Icons.person_outline,
                    autofill: AutofillHints.name,
                  ),
                  const SizedBox(height: 15),
                ],
                _field(
                  _email,
                  'Email',
                  Icons.person_rounded,
                  email: true,
                  autofill: AutofillHints.email,
                ),
                const SizedBox(height: 15),
                _field(
                  _password,
                  'Kata sandi',
                  Icons.lock_rounded,
                  secret: true,
                  autofill: _register
                      ? AutofillHints.newPassword
                      : AutofillHints.password,
                ),
                if (_register) ...[
                  const SizedBox(height: 15),
                  _field(
                    _confirm,
                    'Konfirmasi kata sandi',
                    Icons.lock_outline,
                    secret: true,
                  ),
                  if (_captchaRequired && _captchaWidgetUrl != null) ...[
                    const SizedBox(height: 14),
                    TurnstileCaptchaWidget(
                      widgetUrl: _captchaWidgetUrl!,
                      controller: _turnstileController,
                      compact: true,
                      onTokenChanged: (token) {
                        setState(() {
                          _turnstileToken = token;
                          if (token != null &&
                              token.isNotEmpty &&
                              _error ==
                                  'Selesaikan verifikasi keamanan terlebih dahulu.') {
                            _error = null;
                          }
                        });
                      },
                    ),
                  ] else if (_captchaLoading) ...[
                    const SizedBox(height: 14),
                    const Row(
                      children: [
                        SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _teal,
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Memuat verifikasi keamanan...',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ],
                    ),
                  ],
                ],
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _error!,
                      key: const ValueKey('login-error'),
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ),
                const SizedBox(height: 40),
                SizedBox(
                  width: 269,
                  height: 39,
                  child: FilledButton(
                    onPressed: busy ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F6055),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                    child: Text(
                      _register ? 'Buat akun' : 'Masuk',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: busy ? null : _contact,
                      child: const Text(
                        'Lupa Username/Password',
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFF0F6055),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Masuk dengan Google',
                      onPressed: busy ? null : _google,
                      icon: SvgPicture.asset(
                        'assets/figma/login_google_color.svg',
                        width: 22,
                        height: 22,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool email = false,
    bool secret = false,
    String? autofill,
  }) => TextFormField(
    controller: controller,
    enabled: !context.read<AuthProvider>().isLoading,
    keyboardType: email ? TextInputType.emailAddress : TextInputType.text,
    obscureText: secret && _obscure,
    autocorrect: false,
    enableSuggestions: !secret,
    autofillHints: autofill == null ? null : [autofill],
    textInputAction: secret ? TextInputAction.done : TextInputAction.next,
    onFieldSubmitted: secret ? (_) => _submit() : null,
    style: const TextStyle(fontSize: 13, color: Color(0xFF454545)),
    validator: (value) {
      if (value == null || value.trim().isEmpty) return '$label wajib diisi.';
      if (email &&
          !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())) {
        return 'Masukkan email yang valid.';
      }
      if (controller == _confirm && value != _password.text) {
        return 'Konfirmasi kata sandi tidak sama.';
      }
      return null;
    },
    decoration: InputDecoration(
      hintText: label,
      filled: true,
      fillColor: email ? const Color(0xFFD4D4D4) : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      prefixIcon: Icon(icon, color: const Color(0xFF858585), size: 25),
      suffixIcon: secret
          ? IconButton(
              tooltip: _obscure
                  ? 'Tampilkan kata sandi'
                  : 'Sembunyikan kata sandi',
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(
                _obscure ? Icons.visibility_off : Icons.visibility,
                color: Colors.grey,
              ),
            )
          : null,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(7),
        borderSide: const BorderSide(color: Color(0xFF6C6C6C)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(7),
        borderSide: const BorderSide(color: Color(0xFF6C6C6C)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(7),
        borderSide: const BorderSide(color: _teal, width: 1.5),
      ),
    ),
  );

  @override
  void dispose() {
    for (final controller in [_email, _password, _name, _confirm]) {
      controller.dispose();
    }
    super.dispose();
  }
}
