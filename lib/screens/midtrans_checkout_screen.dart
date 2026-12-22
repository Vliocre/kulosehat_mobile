import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../theme/helavio_theme.dart';

class _PaymentBadge {
  const _PaymentBadge(this.label, this.logoAsset, {this.logoHeight = 14});

  final String label;
  final String logoAsset;
  final double logoHeight;
}

class _PaymentOption {
  const _PaymentOption({
    required this.id,
    required this.label,
    required this.subtitle,
    this.logoAsset,
    this.logoHeight = 18,
    this.accentColor,
  });

  final String id;
  final String label;
  final String subtitle;
  final String? logoAsset;
  final double logoHeight;
  final Color? accentColor;
}

class _PaymentGroup {
  const _PaymentGroup({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badges,
    required this.options,
    this.extraOnly = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<_PaymentBadge> badges;
  final List<_PaymentOption> options;
  final bool extraOnly;
}

/// Layar Pilih Metode Pembayaran (Figma 2151:15) terhubung LIVE ke Midtrans Snap
/// melalui backend Laravel `/api/premium/payments`.
class PaymentMethodScreen extends StatefulWidget {
  const PaymentMethodScreen({
    super.key,
    required this.planName,
    required this.planKey,
    required this.days,
    required this.amount,
    this.doctorId,
    this.initialPayment,
    this.api,
    this.openExternalUrl,
  });

  final String planName;
  final String planKey;
  final int days;
  final int amount;
  final int? doctorId;
  final Map<String, dynamic>? initialPayment;
  final ApiService? api;
  final Future<void> Function(Uri uri)? openExternalUrl;

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

typedef MidtransCheckoutScreen = PaymentMethodScreen;

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  static const List<_PaymentGroup> _groups = [
    _PaymentGroup(
      id: 'ewallet',
      title: 'E-Wallet',
      subtitle: 'Bayar instan lewat dompet digital',
      badges: [
        _PaymentBadge('GoPay', 'assets/payments/gopay.webp', logoHeight: 14),
        _PaymentBadge('QRIS', 'assets/payments/qris.svg', logoHeight: 13),
        _PaymentBadge(
          'ShopeePay',
          'assets/payments/shopeepay.svg',
          logoHeight: 15,
        ),
      ],
      options: [
        _PaymentOption(
          id: 'qris',
          label: 'QRIS',
          subtitle: 'Scan instan',
          logoAsset: 'assets/payments/qris.svg',
          logoHeight: 16,
          accentColor: Color(0xFF0B6357),
        ),
        _PaymentOption(
          id: 'gopay',
          label: 'GoPay',
          subtitle: 'Bayar instan',
          logoAsset: 'assets/payments/gopay.webp',
          logoHeight: 17,
          accentColor: Color(0xFF00AED6),
        ),
        _PaymentOption(
          id: 'shopeepay',
          label: 'ShopeePay',
          subtitle: 'Bayar instan',
          logoAsset: 'assets/payments/shopeepay.svg',
          logoHeight: 17,
          accentColor: Color(0xFFEE4D2D),
        ),
      ],
    ),
    _PaymentGroup(
      id: 'bank_transfer',
      title: 'Transfer Bank',
      subtitle: 'Virtual Account',
      badges: [
        _PaymentBadge('BCA', 'assets/payments/bca.svg', logoHeight: 14),
        _PaymentBadge('BNI', 'assets/payments/bni.svg', logoHeight: 13),
        _PaymentBadge('Mandiri', 'assets/payments/mandiri.svg', logoHeight: 15),
      ],
      options: [
        _PaymentOption(
          id: 'bca_va',
          label: 'BCA',
          subtitle: 'Virtual Account',
          logoAsset: 'assets/payments/bca.svg',
          logoHeight: 17,
          accentColor: Color(0xFF00529C),
        ),
        _PaymentOption(
          id: 'bni_va',
          label: 'BNI',
          subtitle: 'Virtual Account',
          logoAsset: 'assets/payments/bni.svg',
          logoHeight: 15,
          accentColor: Color(0xFFC2410C),
        ),
        _PaymentOption(
          id: 'mandiri_va',
          label: 'Mandiri',
          subtitle: 'Virtual Account',
          logoAsset: 'assets/payments/mandiri.svg',
          logoHeight: 18,
          accentColor: Color(0xFF003A70),
        ),
        _PaymentOption(
          id: 'bri_va',
          label: 'BRI',
          subtitle: 'Virtual Account',
          logoAsset: 'assets/payments/bri.svg',
          logoHeight: 15,
          accentColor: Color(0xFF00529C),
        ),
      ],
    ),
    _PaymentGroup(
      id: 'card',
      title: 'Kartu Pembayaran',
      subtitle: 'Kredit & debit online',
      badges: [
        _PaymentBadge('VISA', 'assets/payments/visa.svg', logoHeight: 13),
        _PaymentBadge(
          'Mastercard',
          'assets/payments/mastercard.svg',
          logoHeight: 16,
        ),
        _PaymentBadge('JCB', 'assets/payments/jcb.svg', logoHeight: 16),
      ],
      options: [
        _PaymentOption(
          id: 'credit_card',
          label: 'Visa / Mastercard / JCB',
          subtitle: 'Pembayaran kartu online 3DS',
          logoAsset: 'assets/payments/visa.svg',
          logoHeight: 16,
          accentColor: Color(0xFF1A1F71),
        ),
      ],
    ),
    _PaymentGroup(
      id: 'retail',
      title: 'Gerai Retail',
      subtitle: 'Bayar tunai di kasir',
      badges: [
        _PaymentBadge(
          'Alfamart',
          'assets/payments/alfamart.png',
          logoHeight: 16,
        ),
        _PaymentBadge(
          'Indomaret',
          'assets/payments/indomaret.png',
          logoHeight: 16,
        ),
      ],
      options: [
        _PaymentOption(
          id: 'alfamart',
          label: 'Alfamart',
          subtitle: 'Kode bayar kasir',
          logoAsset: 'assets/payments/alfamart.png',
          logoHeight: 18,
          accentColor: Color(0xFFB91C1C),
        ),
        _PaymentOption(
          id: 'indomaret',
          label: 'Indomaret',
          subtitle: 'Kode bayar kasir',
          logoAsset: 'assets/payments/indomaret.png',
          logoHeight: 18,
          accentColor: Color(0xFF1D4ED8),
        ),
      ],
    ),
    _PaymentGroup(
      id: 'cardless',
      title: 'Cicilan Tanpa Kartu',
      subtitle: 'PayLater fleksibel',
      badges: [
        _PaymentBadge('Akulaku', 'assets/payments/akulaku.svg', logoHeight: 16),
        _PaymentBadge('Kredivo', 'assets/payments/kredivo.svg', logoHeight: 16),
      ],
      options: [
        _PaymentOption(
          id: 'akulaku',
          label: 'Akulaku PayLater',
          subtitle: 'Cicilan fleksibel',
          logoAsset: 'assets/payments/akulaku.svg',
          logoHeight: 18,
          accentColor: Color(0xFFB91C1C),
        ),
        _PaymentOption(
          id: 'kredivo',
          label: 'Kredivo',
          subtitle: 'Bayar 30 hari / cicil',
          logoAsset: 'assets/payments/kredivo.svg',
          logoHeight: 18,
          accentColor: Color(0xFF0369A1),
        ),
      ],
    ),
    _PaymentGroup(
      id: 'other_bank',
      title: 'Bank & Dompet Lainnya',
      subtitle: 'Permata, BSI',
      badges: [
        _PaymentBadge('Permata', 'assets/payments/permata.svg', logoHeight: 15),
        _PaymentBadge('BSI', 'assets/payments/bsi.svg', logoHeight: 15),
      ],
      options: [
        _PaymentOption(
          id: 'permata_va',
          label: 'Permata VA',
          subtitle: 'Virtual Account',
          logoAsset: 'assets/payments/permata.svg',
          logoHeight: 17,
          accentColor: Color(0xFF0B6357),
        ),
        _PaymentOption(
          id: 'bsi_va',
          label: 'BSI VA',
          subtitle: 'Virtual Account',
          logoAsset: 'assets/payments/bsi.svg',
          logoHeight: 17,
          accentColor: Color(0xFF0F5132),
        ),
      ],
      extraOnly: true,
    ),
  ];

  late final ApiService _api;
  Map<String, dynamic>? _activePayment;

  String _selectedGroupId = 'ewallet';
  String _selectedOptionId = 'qris';
  bool _showAllMethods = false;
  bool _processing = false;
  bool _checkingStatus = false;
  String? _statusBanner;
  String? _errorBanner;

  String get _orderId => _activePayment?['order_id']?.toString() ?? '';
  String get _paymentStatus =>
      _activePayment?['status']?.toString() ?? 'pending';
  bool get _isPaid => _paymentStatus == 'paid';

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ApiService();
    if (widget.initialPayment != null) {
      _activePayment = Map<String, dynamic>.from(widget.initialPayment!);
    }
  }

  void _selectGroup(_PaymentGroup group) {
    setState(() {
      _selectedGroupId = group.id;
      final belongsToGroup = group.options.any(
        (opt) => opt.id == _selectedOptionId,
      );
      if (!belongsToGroup && group.options.isNotEmpty) {
        _selectedOptionId = group.options.first.id;
      }
    });
  }

  Future<void> _handlePayNow() async {
    if (_processing) return;
    setState(() {
      _processing = true;
      _errorBanner = null;
      _statusBanner = null;
    });

    try {
      String orderId = _orderId;
      if (orderId.isEmpty) {
        final created = await _api.createPremiumPayment(
          widget.planKey,
          doctorId: widget.doctorId,
        );
        if (!mounted) return;
        final createdData = created['data'];
        if (created['success'] == true &&
            createdData is Map<String, dynamic> &&
            createdData['payment'] is Map<String, dynamic>) {
          _activePayment = Map<String, dynamic>.from(
            createdData['payment'] as Map<String, dynamic>,
          );
          orderId = _orderId;
        } else {
          setState(() {
            _errorBanner =
                created['message']?.toString() ??
                'Pesanan pembayaran gagal dibuat. Coba lagi.';
          });
          return;
        }
      }

      final checkoutRes = await _api.createPremiumCheckout(
        orderId,
        paymentMethod: _selectedOptionId,
      );
      if (!mounted) return;

      final data = checkoutRes['data'];
      if (checkoutRes['success'] == true && data is Map<String, dynamic>) {
        if (data['payment'] is Map<String, dynamic>) {
          _activePayment = Map<String, dynamic>.from(
            data['payment'] as Map<String, dynamic>,
          );
        }
        final redirectUrl =
            data['redirect_url']?.toString() ??
            _activePayment?['checkout_url']?.toString() ??
            '';
        final returnUrl = data['return_url']?.toString() ?? '';

        if (redirectUrl.isEmpty) {
          setState(() {
            _errorBanner = 'Tautan pembayaran tidak tersedia.';
          });
          return;
        }

        if (WebViewPlatform.instance != null) {
          await Navigator.of(context).push<bool>(
            MaterialPageRoute<bool>(
              builder: (_) => _MidtransSnapWebViewScreen(
                checkoutUrl: redirectUrl,
                returnUrlPrefix: returnUrl,
              ),
            ),
          );
          if (!mounted) return;
          await _refreshPaymentStatus();
        } else {
          final uri = Uri.tryParse(redirectUrl);
          if (uri != null) {
            try {
              final launcher =
                  widget.openExternalUrl ??
                  (u) => launchUrl(u, mode: LaunchMode.externalApplication);
              await launcher(uri);
            } catch (_) {}
          }
          if (!mounted) return;
          setState(() {
            _statusBanner =
                'Halaman pembayaran dibuka. Setelah menyelesaikan pembayaran, tekan Periksa Status Pembayaran.';
          });
        }
      } else {
        setState(() {
          _errorBanner =
              checkoutRes['message']?.toString() ??
              'Halaman pembayaran belum dapat dibuka. Silakan coba lagi.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorBanner =
            'Gagal terhubung ke server pembayaran. Pastikan koneksi internet dan server Laravel aktif.';
      });
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _refreshPaymentStatus() async {
    if (_checkingStatus || _orderId.isEmpty) return;
    setState(() {
      _checkingStatus = true;
      _errorBanner = null;
    });

    try {
      final res = await _api.refreshPremiumPaymentStatus(_orderId);
      if (!mounted) return;

      final data = res['data'];
      if (res['success'] == true && data is Map<String, dynamic>) {
        if (data['payment'] is Map<String, dynamic>) {
          _activePayment = Map<String, dynamic>.from(
            data['payment'] as Map<String, dynamic>,
          );
        }
        setState(() {
          _statusBanner =
              res['message']?.toString() ?? 'Status pembayaran diperbarui.';
        });
        if (_isPaid) {
          try {
            await context.read<AuthProvider>().refreshProfile();
          } catch (_) {}
        }
      } else {
        setState(() {
          _errorBanner =
              res['message']?.toString() ??
              'Status pembayaran belum bisa diperiksa.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorBanner = 'Gagal memeriksa status pembayaran.';
      });
    } finally {
      if (mounted) setState(() => _checkingStatus = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleGroups = _groups
        .where((group) => _showAllMethods || !group.extraOnly)
        .toList();

    return Scaffold(
      backgroundColor: HelavioColors.canvas,
      appBar: AppBar(
        backgroundColor: HelavioColors.tealDark,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Pilih Metode Pembayaran',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: HelavioColors.border),
                    boxShadow: HelavioColors.cardShadow,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Ringkasan Pesanan',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: HelavioColors.muted,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${widget.planName} (${widget.days} hari)',
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: HelavioColors.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _orderId.isNotEmpty
                                  ? 'Pesanan $_orderId'
                                  : 'Akses penuh Web & Mobile',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: HelavioColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _formatRupiah(widget.amount),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: HelavioColors.tealDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(_isPaid),
                            child: const Text(
                              'Ubah paket',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: HelavioColors.teal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (_statusBanner != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: _isPaid
                          ? HelavioColors.successSoft
                          : HelavioColors.softTint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          _isPaid
                              ? Icons.check_circle_rounded
                              : Icons.info_outline_rounded,
                          size: 18,
                          color: _isPaid
                              ? HelavioColors.successInk
                              : HelavioColors.tealDark,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _statusBanner!,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: _isPaid
                                  ? HelavioColors.successInk
                                  : HelavioColors.tealDark,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_errorBanner != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: HelavioColors.dangerSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 18,
                          color: HelavioColors.dangerInk,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorBanner!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: HelavioColors.dangerInk,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                const Padding(
                  padding: EdgeInsets.only(left: 2, bottom: 10),
                  child: Text(
                    'Metode Pembayaran',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: HelavioColors.ink,
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: HelavioColors.cardShadow,
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < visibleGroups.length; i++) ...[
                        _buildGroupTile(visibleGroups[i]),
                        const Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: HelavioColors.divider,
                        ),
                      ],
                      InkWell(
                        key: const ValueKey('payment-toggle-all'),
                        onTap: () =>
                            setState(() => _showAllMethods = !_showAllMethods),
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(20),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 15,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _showAllMethods
                                      ? 'Sembunyikan metode tambahan'
                                      : 'Lihat semua metode pembayaran',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: HelavioColors.tealDark,
                                  ),
                                ),
                              ),
                              Icon(
                                _showAllMethods
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                color: HelavioColors.tealDark,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_orderId.isNotEmpty && !_isPaid) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const ValueKey('payment-check-status-button'),
                    onPressed: _checkingStatus ? null : _refreshPaymentStatus,
                    style: FilledButton.styleFrom(
                      backgroundColor: HelavioColors.softTint,
                      foregroundColor: HelavioColors.tealDark,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _checkingStatus
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: HelavioColors.tealDark,
                            ),
                          )
                        : const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(
                      _checkingStatus
                          ? 'Memeriksa Status...'
                          : 'Periksa Status Pembayaran',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              boxShadow: HelavioColors.dockShadow,
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total Pembayaran',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: HelavioColors.muted,
                              ),
                            ),
                            Text(
                              _formatRupiah(widget.amount),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: HelavioColors.tealDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: HelavioColors.softTint,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified_user_outlined,
                              size: 14,
                              color: HelavioColors.tealDark,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'Pembayaran Aman',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: HelavioColors.tealDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      key: const ValueKey('payment-pay-now-button'),
                      onPressed: _isPaid
                          ? () => Navigator.of(context).pop(true)
                          : (_processing ? null : _handlePayNow),
                      style: FilledButton.styleFrom(
                        backgroundColor: HelavioColors.tealDark,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _processing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _isPaid
                                  ? 'Selesai & Kembali'
                                  : 'Bayar Sekarang',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoWidget(
    String assetPath,
    String fallbackLabel, {
    required double height,
    double maxWidth = 54,
  }) {
    final fallback = Text(
      fallbackLabel,
      style: const TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        color: HelavioColors.ink,
      ),
    );
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: height + 4),
      child: assetPath.endsWith('.svg')
          ? SvgPicture.asset(
              assetPath,
              height: height,
              fit: BoxFit.contain,
              placeholderBuilder: (_) => fallback,
            )
          : Image.asset(
              assetPath,
              height: height,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }

  Widget _buildGroupTile(_PaymentGroup group) {
    final isSelected = _selectedGroupId == group.id;

    return Padding(
      padding: EdgeInsets.all(isSelected ? 8 : 0),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEDF6F4) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: InkWell(
          key: ValueKey('payment-group-${group.id}'),
          onTap: () => _selectGroup(group),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isSelected ? 12 : 16,
              vertical: 14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      size: 20,
                      color: isSelected
                          ? HelavioColors.tealDark
                          : const Color(0xFF9BB4AE),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: HelavioColors.ink,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            group.subtitle,
                            style: const TextStyle(
                              fontSize: 11,
                              color: HelavioColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Wrap(
                      spacing: 5,
                      runSpacing: 4,
                      alignment: WrapAlignment.end,
                      children: [
                        for (final badge in group.badges)
                          Container(
                            height: 26,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Colors.white
                                  : const Color(0xFFF4F8F7),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            alignment: Alignment.center,
                            child: _buildLogoWidget(
                              badge.logoAsset,
                              badge.label,
                              height: badge.logoHeight,
                              maxWidth: 46,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                if (isSelected) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in group.options)
                        _buildOptionChip(option),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOptionChip(_PaymentOption option) {
    final active = _selectedOptionId == option.id;

    return InkWell(
      key: ValueKey('payment-option-${option.id}'),
      onTap: () => setState(() => _selectedOptionId = option.id),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: active ? HelavioColors.tealDark : Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: HelavioColors.ink.withValues(alpha: active ? 0.10 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (option.logoAsset != null) ...[
              Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: _buildLogoWidget(
                  option.logoAsset!,
                  option.label,
                  height: option.logoHeight,
                  maxWidth: 58,
                ),
              ),
              const SizedBox(width: 9),
            ],
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  option.label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : HelavioColors.ink,
                  ),
                ),
                Text(
                  option.subtitle,
                  style: TextStyle(
                    fontSize: 10,
                    color: active
                        ? Colors.white.withValues(alpha: 0.82)
                        : HelavioColors.muted,
                  ),
                ),
              ],
            ),
            if (active) ...[
              const SizedBox(width: 7),
              const Icon(
                Icons.check_circle_rounded,
                size: 16,
                color: Colors.white,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MidtransSnapWebViewScreen extends StatefulWidget {
  const _MidtransSnapWebViewScreen({
    required this.checkoutUrl,
    required this.returnUrlPrefix,
  });

  final String checkoutUrl;
  final String returnUrlPrefix;

  @override
  State<_MidtransSnapWebViewScreen> createState() =>
      _MidtransSnapWebViewScreenState();
}

class _MidtransSnapWebViewScreenState
    extends State<_MidtransSnapWebViewScreen> {
  late final WebViewController _controller;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (value) {
            if (!mounted) return;
            setState(() => _progress = value / 100);
          },
          onNavigationRequest: (request) {
            final url = request.url;
            if (url.contains('/payments/midtrans/mobile-return') ||
                (widget.returnUrlPrefix.isNotEmpty &&
                    url.startsWith(widget.returnUrlPrefix))) {
              if (mounted) Navigator.of(context).pop(true);
              return NavigationDecision.prevent;
            }
            final uri = Uri.tryParse(url);
            if (uri != null &&
                uri.scheme.isNotEmpty &&
                uri.scheme != 'http' &&
                uri.scheme != 'https' &&
                uri.scheme != 'about') {
              launchUrl(uri, mode: LaunchMode.externalApplication);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.checkoutUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: HelavioColors.tealDark,
        foregroundColor: Colors.white,
        title: const Text(
          'Selesaikan Pembayaran',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Tutup',
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: Column(
        children: [
          if (_progress < 1)
            LinearProgressIndicator(
              value: _progress > 0 ? _progress : null,
              color: HelavioColors.tealDark,
              backgroundColor: HelavioColors.softTintAlt,
              minHeight: 3,
            ),
          Expanded(child: WebViewWidget(controller: _controller)),
        ],
      ),
    );
  }
}

String _formatRupiah(int amount) {
  final raw = amount.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final posFromRight = raw.length - i;
    buffer.write(raw[i]);
    if (posFromRight > 1 && posFromRight % 3 == 1) {
      buffer.write('.');
    }
  }
  return 'Rp${buffer.toString()}';
}
