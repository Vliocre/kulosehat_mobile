import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/turnstile_captcha_widget.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const _tealDark = Color(0xFF0B6357);
  static const _teal = Color(0xFF0F796B);
  static const _canvas = Color(0xFFF4F8F7);
  static const _ink = Color(0xFF0F2623);
  static const _muted = Color(0xFF526A65);

  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmController = TextEditingController();
  final TurnstileCaptchaController _turnstileController =
      TurnstileCaptchaController();

  bool obscurePassword = true;
  bool obscureConfirm = true;
  bool isLoading = false;
  bool _loadingCaptcha = true;
  bool _captchaRequired = false;
  bool _isDoctorTab = false;
  String? _captchaWidgetUrl;
  String? _turnstileToken;

  @override
  void initState() {
    super.initState();
    _loadCaptchaConfig();
  }

  Future<void> _loadCaptchaConfig() async {
    final auth = context.read<AuthProvider>();
    final config = await auth.fetchCaptchaConfig();
    if (!mounted) return;
    final enabled = config['enabled'] == true;
    final widgetUrl =
        config['widget_url']?.toString() ??
        '${ApiService.webBaseUrl}/captcha/turnstile';
    setState(() {
      _loadingCaptcha = false;
      _captchaRequired = enabled;
      _captchaWidgetUrl = enabled ? widgetUrl : null;
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: _tealDark,
        foregroundColor: Colors.white,
        title: const Text(
          'Daftar Akun Baru',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFDDEAE6)),
                  boxShadow: [
                    BoxShadow(
                      color: _ink.withValues(alpha: 0.05),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_tealDark, _teal],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(
                          Icons.health_and_safety_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Center(
                      child: Text(
                        'Buat Akun Helavio',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: _ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Center(
                      child: Text(
                        'Satu akun terhubung untuk aplikasi mobile dan website Helavio.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _muted,
                          fontSize: 13.5,
                          height: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF5F3),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _isDoctorTab = false),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: !_isDoctorTab
                                      ? _tealDark
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Pengguna',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: !_isDoctorTab
                                        ? Colors.white
                                        : _muted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _isDoctorTab = true),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: _isDoctorTab
                                      ? _tealDark
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Dokter',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _isDoctorTab
                                        ? Colors.white
                                        : _muted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    buildTextField(
                      controller: nameController,
                      hint: 'Nama lengkap',
                      icon: Icons.person_outline_rounded,
                    ),
                    const SizedBox(height: 14),
                    buildTextField(
                      controller: emailController,
                      hint: 'Alamat email',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 14),
                    buildTextField(
                      controller: passwordController,
                      hint: 'Kata sandi (min. 8 karakter)',
                      icon: Icons.lock_outline_rounded,
                      obscure: obscurePassword,
                      suffix: IconButton(
                        icon: Icon(
                          obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: _muted,
                        ),
                        onPressed: () {
                          setState(() {
                            obscurePassword = !obscurePassword;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    buildTextField(
                      controller: confirmController,
                      hint: 'Konfirmasi kata sandi',
                      icon: Icons.lock_outline_rounded,
                      obscure: obscureConfirm,
                      suffix: IconButton(
                        icon: Icon(
                          obscureConfirm
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: _muted,
                        ),
                        onPressed: () {
                          setState(() {
                            obscureConfirm = !obscureConfirm;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_loadingCaptcha)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: _tealDark,
                            ),
                          ),
                        ),
                      )
                    else if (_captchaRequired && _captchaWidgetUrl != null)
                      TurnstileCaptchaWidget(
                        widgetUrl: _captchaWidgetUrl!,
                        controller: _turnstileController,
                        onTokenChanged: (token) {
                          setState(() => _turnstileToken = token);
                        },
                      ),
                    const SizedBox(height: 20),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: _tealDark,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: isLoading
                          ? null
                          : () => _handleRegister(context),
                      child: isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : const Text(
                              'Daftar Sekarang',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                    const SizedBox(height: 18),
                    const Center(
                      child: Text(
                        'Atau daftar dengan',
                        style: TextStyle(color: _muted, fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 14),
                    socialButton(
                      'Daftar dengan Google',
                      Icons.g_mobiledata_rounded,
                      () => _handleGoogleSignIn(context),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF5F3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: _isDoctorTab ? _tealDark : _muted,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Daftar sebagai Dokter? Verifikasi IDI, STR, dan SIP dilakukan melalui portal web Helavio.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: _isDoctorTab ? _ink : _muted,
                                fontWeight: _isDoctorTab
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text.rich(
                          TextSpan(
                            text: 'Sudah punya akun? ',
                            style: TextStyle(color: _muted, fontSize: 13.5),
                            children: [
                              TextSpan(
                                text: 'Masuk sekarang',
                                style: TextStyle(
                                  color: _tealDark,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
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
    );
  }

  Widget buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    Widget? suffix,
    TextInputType? keyboardType,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF4FAF8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD5E6E1)),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
        style: const TextStyle(color: _ink, fontSize: 14),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: _tealDark),
          suffixIcon: suffix,
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFF7B938D)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Widget socialButton(String text, IconData icon, VoidCallback onTap) {
    return OutlinedButton.icon(
      onPressed: isLoading ? null : onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: _tealDark,
        padding: const EdgeInsets.symmetric(vertical: 13),
        side: const BorderSide(color: Color(0xFFD5E6E1)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: Icon(icon, size: 22),
      label: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    );
  }

  Future<void> _handleRegister(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirm = confirmController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty || confirm.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Semua field wajib diisi.')),
      );
      return;
    }

    if (password.length < 8) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Kata sandi minimal 8 karakter.')),
      );
      return;
    }

    if (password != confirm) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Konfirmasi kata sandi tidak sama.')),
      );
      return;
    }

    if (_captchaRequired &&
        (_turnstileToken == null || _turnstileToken!.isEmpty)) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Selesaikan verifikasi keamanan terlebih dahulu.'),
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    final auth = context.read<AuthProvider>();

    try {
      final ok = await auth.registerWithEmail(
        name,
        email,
        password,
        confirm,
        turnstileToken: _turnstileToken,
      );

      if (ok) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Registrasi berhasil.')),
        );
        if (!mounted) return;
        navigator.pop();
      } else {
        if (_captchaRequired) {
          _turnstileToken = null;
          _turnstileController.reset();
        }
        messenger.showSnackBar(
          SnackBar(content: Text(auth.errorMessage ?? 'Registrasi gagal.')),
        );
      }
    } catch (_) {
      if (_captchaRequired) {
        _turnstileToken = null;
        _turnstileController.reset();
      }
      messenger.showSnackBar(
        const SnackBar(content: Text('Tidak bisa terhubung ke server.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> _handleGoogleSignIn(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final auth = context.read<AuthProvider>();

    setState(() {
      isLoading = true;
    });

    try {
      final ok = await auth.loginWithGoogle();

      if (ok) {
        if (!mounted) return;
        navigator.pop();
      } else {
        messenger.showSnackBar(
          SnackBar(content: Text(auth.errorMessage ?? 'Login Google gagal.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }
}
