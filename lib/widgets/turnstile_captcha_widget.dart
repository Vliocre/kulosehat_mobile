import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class TurnstileCaptchaController {
  VoidCallback? _onReset;

  void _attach(VoidCallback onReset) {
    _onReset = onReset;
  }

  void _detach() {
    _onReset = null;
  }

  void reset() {
    _onReset?.call();
  }
}

enum _TurnstileState { loading, waiting, verified, expired, error }

class TurnstileCaptchaWidget extends StatefulWidget {
  const TurnstileCaptchaWidget({
    super.key,
    required this.widgetUrl,
    required this.onTokenChanged,
    this.controller,
    this.compact = false,
  });

  final String widgetUrl;
  final ValueChanged<String?> onTokenChanged;
  final TurnstileCaptchaController? controller;
  final bool compact;

  @override
  State<TurnstileCaptchaWidget> createState() => _TurnstileCaptchaWidgetState();
}

class _TurnstileCaptchaWidgetState extends State<TurnstileCaptchaWidget> {
  static const _teal = Color(0xFF0B6357);
  static const _ink = Color(0xFF0F2623);
  static const _muted = Color(0xFF526A65);
  static const _surface = Color(0xFFF4FAF8);
  static const _border = Color(0xFFCBE3DC);

  WebViewController? _webController;
  _TurnstileState _state = _TurnstileState.loading;
  String? _errorDetail;

  bool get _webViewSupported => WebViewPlatform.instance != null;

  @override
  void initState() {
    super.initState();
    widget.controller?._attach(_resetWidget);
    _initWebView();
  }

  @override
  void didUpdateWidget(covariant TurnstileCaptchaWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach();
      widget.controller?._attach(_resetWidget);
    }
    if (oldWidget.widgetUrl != widget.widgetUrl) {
      _resetWidget();
    }
  }

  void _initWebView() {
    if (!_webViewSupported) {
      _state = _TurnstileState.error;
      _errorDetail =
          'Widget Turnstile aktif di perangkat Android dan iOS. Gunakan perangkat mobile untuk verifikasi.';
      return;
    }

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(_surface)
      ..addJavaScriptChannel(
        'TurnstileChannel',
        onMessageReceived: _handleChannelMessage,
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (!mounted || _state != _TurnstileState.loading) return;
            setState(() => _state = _TurnstileState.waiting);
          },
          onWebResourceError: (error) {
            if (!mounted || error.isForMainFrame == false) return;
            widget.onTokenChanged(null);
            setState(() {
              _state = _TurnstileState.error;
              _errorDetail =
                  'Gagal memuat Cloudflare Turnstile. Pastikan server Laravel aktif dan dapat diakses.';
            });
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.widgetUrl));

    _webController = controller;
  }

  void _handleChannelMessage(JavaScriptMessage message) {
    if (!mounted) return;
    try {
      final decoded = jsonDecode(message.message);
      if (decoded is! Map<String, dynamic>) return;
      final type = (decoded['type'] ?? decoded['event'])?.toString();
      switch (type) {
        case 'ready':
          if (_state != _TurnstileState.verified) {
            setState(() {
              _state = _TurnstileState.waiting;
              _errorDetail = null;
            });
          }
        case 'success':
          final token = decoded['token']?.toString();
          if (token != null && token.isNotEmpty) {
            widget.onTokenChanged(token);
            setState(() {
              _state = _TurnstileState.verified;
              _errorDetail = null;
            });
          }
        case 'expired':
          widget.onTokenChanged(null);
          setState(() {
            _state = _TurnstileState.expired;
            _errorDetail = 'Token kedaluwarsa. Centang ulang verifikasi.';
          });
        case 'unavailable':
        case 'error':
          widget.onTokenChanged(null);
          setState(() {
            _state = _TurnstileState.error;
            _errorDetail =
                'Verifikasi gagal dimuat. Tekan muat ulang untuk mencoba lagi.';
          });
      }
    } catch (_) {
      widget.onTokenChanged(null);
    }
  }

  void _resetWidget() {
    widget.onTokenChanged(null);
    if (!mounted) return;
    if (!_webViewSupported) {
      setState(() => _state = _TurnstileState.error);
      return;
    }
    setState(() {
      _state = _TurnstileState.loading;
      _errorDetail = null;
    });
    _webController?.loadRequest(Uri.parse(widget.widgetUrl));
  }

  @override
  void dispose() {
    widget.controller?._detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (String? badgeText, Color badgeBg, Color badgeFg, Color borderColor) =
        switch (_state) {
          _TurnstileState.verified => (
            'Terverifikasi',
            const Color(0xFFDCFCE7),
            const Color(0xFF166534),
            _teal,
          ),
          _TurnstileState.expired => (
            'Kedaluwarsa',
            const Color(0xFFFEF3C7),
            const Color(0xFF92400E),
            const Color(0xFFD97706),
          ),
          _TurnstileState.error => (
            'Perlu Muat Ulang',
            const Color(0xFFFEE4E2),
            const Color(0xFFB42318),
            const Color(0xFFD92D20),
          ),
          _TurnstileState.loading || _TurnstileState.waiting => (
            null,
            Colors.transparent,
            Colors.transparent,
            _border,
          ),
        };

    return Container(
      key: const ValueKey('turnstile-captcha-card'),
      padding: EdgeInsets.all(widget.compact ? 12 : 14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: borderColor,
          width: _state == _TurnstileState.verified ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                _state == _TurnstileState.verified
                    ? Icons.verified_user_rounded
                    : Icons.shield_outlined,
                color: _state == _TurnstileState.error
                    ? const Color(0xFFD92D20)
                    : _teal,
                size: 18,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Verifikasi Keamanan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
              ),
              if (badgeText != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: badgeFg,
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              SizedBox(
                width: 30,
                height: 30,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  tooltip: 'Muat ulang CAPTCHA',
                  onPressed: _resetWidget,
                  icon: const Icon(
                    Icons.refresh_rounded,
                    size: 18,
                    color: _muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_webViewSupported && _webController != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: widget.compact ? 82 : 90,
                child: Stack(
                  children: [
                    WebViewWidget(controller: _webController!),
                    if (_state == _TurnstileState.loading)
                      const ColoredBox(
                        color: _surface,
                        child: Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: _teal,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _border),
              ),
              child: Text(
                _errorDetail ?? 'Widget Turnstile tersedia di Android dan iOS.',
                style: const TextStyle(fontSize: 12, color: _muted, height: 1.4),
              ),
            ),
          if (_errorDetail != null && _webViewSupported) ...[
            const SizedBox(height: 6),
            Text(
              _errorDetail!,
              style: const TextStyle(
                fontSize: 11.5,
                color: Color(0xFFB42318),
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 6),
          const Text(
            'Dilindungi Cloudflare Turnstile, terhubung dengan sistem keamanan website Helavio.',
            style: TextStyle(fontSize: 11, color: _muted, height: 1.35),
          ),
        ],
      ),
    );
  }
}
