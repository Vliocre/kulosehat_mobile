import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../theme/helavio_theme.dart';
import 'midtrans_checkout_screen.dart';

class PremiumPlansScreen extends StatefulWidget {
  const PremiumPlansScreen({
    super.key,
    this.api,
    this.doctorId,
    this.openExternalUrl,
  });

  final ApiService? api;
  final int? doctorId;
  final Future<void> Function(Uri uri)? openExternalUrl;

  @override
  State<PremiumPlansScreen> createState() => _PremiumPlansScreenState();
}

class _PremiumPlansScreenState extends State<PremiumPlansScreen> {
  static const List<Map<String, dynamic>> _fallbackPlans = [
    {
      'key': 'quarterly',
      'name': 'Premium 3 Bulan',
      'days': 90,
      'amount': 129000,
      'description': 'Pendampingan kesehatan berkelanjutan selama 90 hari.',
      'recommended': true,
    },
    {
      'key': 'monthly',
      'name': 'Premium Bulanan',
      'days': 30,
      'amount': 49000,
      'description': 'Cocok untuk konsultasi rutin selama 30 hari.',
      'recommended': false,
    },
    {
      'key': 'yearly',
      'name': 'Premium Tahunan',
      'days': 365,
      'amount': 399000,
      'description': 'Akses penuh kebutuhan kesehatan keluarga setahun.',
      'recommended': false,
    },
  ];

  late final ApiService _api;
  List<Map<String, dynamic>> _plans = _fallbackPlans;
  Map<String, dynamic>? _pendingPayment;
  bool _loading = true;
  bool _paymentAvailable = true;
  bool _isPremium = false;
  String? _premiumUntil;
  String _selectedPlanKey = 'quarterly';

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ApiService();
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    setState(() => _loading = true);
    try {
      final res = await _api.getPremiumPlans();
      if (!mounted) return;
      final data = res['data'];
      if (res['success'] == true && data is Map<String, dynamic>) {
        final rawPlans = data['plans'];
        final parsed = <Map<String, dynamic>>[];
        if (rawPlans is List) {
          for (final item in rawPlans) {
            if (item is Map<String, dynamic>) parsed.add(item);
          }
        }
        // Order recommended plan first just like Figma 2151:14.
        parsed.sort((a, b) {
          final aRec = a['recommended'] == true ? 0 : 1;
          final bRec = b['recommended'] == true ? 0 : 1;
          return aRec.compareTo(bRec);
        });
        setState(() {
          if (parsed.isNotEmpty) _plans = parsed;
          _paymentAvailable = data['payment_available'] == true;
          _isPremium = data['is_premium'] == true;
          _premiumUntil = data['premium_until']?.toString();
          _pendingPayment = data['pending_payment'] is Map<String, dynamic>
              ? Map<String, dynamic>.from(
                  data['pending_payment'] as Map<String, dynamic>,
                )
              : null;
          if (!_plans.any((p) => p['key']?.toString() == _selectedPlanKey) &&
              _plans.isNotEmpty) {
            _selectedPlanKey = _plans.first['key']?.toString() ?? 'quarterly';
          }
        });
      }
    } catch (_) {
      // Keep fallback plans visible so the screen remains usable offline.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, dynamic> get _selectedPlan {
    for (final plan in _plans) {
      if (plan['key']?.toString() == _selectedPlanKey) return plan;
    }
    return _plans.first;
  }

  Future<void> _openPaymentMethods({
    Map<String, dynamic>? existingPayment,
  }) async {
    final selected = _selectedPlan;
    final planName =
        existingPayment?['plan_name']?.toString() ??
        selected['name']?.toString() ??
        'Helavio Premium';
    final planKey =
        existingPayment?['plan']?.toString() ??
        selected['key']?.toString() ??
        'quarterly';
    final days =
        (existingPayment?['days'] as num?)?.toInt() ??
        (selected['days'] as num?)?.toInt() ??
        90;
    final amount =
        (existingPayment?['amount'] as num?)?.toInt() ??
        (selected['amount'] as num?)?.toInt() ??
        129000;

    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PaymentMethodScreen(
          planName: planName,
          planKey: planKey,
          days: days,
          amount: amount,
          doctorId: widget.doctorId,
          initialPayment: existingPayment,
          api: _api,
          openExternalUrl: widget.openExternalUrl,
        ),
      ),
    );
    if (!mounted) return;
    try {
      await context.read<AuthProvider>().refreshProfile();
    } catch (_) {}
    await _loadPlans();
  }

  @override
  Widget build(BuildContext context) {
    bool authPremium = _isPremium;
    String? authUntil = _premiumUntil;
    try {
      final auth = context.watch<AuthProvider>();
      authPremium = _isPremium || auth.isPremium;
      authUntil = _premiumUntil ?? auth.premiumUntil;
    } catch (_) {}

    final selected = _selectedPlan;
    final selectedAmount = (selected['amount'] as num?)?.toInt() ?? 0;

    return Scaffold(
      backgroundColor: HelavioColors.canvas,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: HelavioColors.headerGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 18, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Expanded(
                          child: Text(
                            'Helavio Premium',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: authPremium
                                ? HelavioColors.successSoft
                                : Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            authPremium ? 'Premium Aktif' : 'Akun Gratis',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: authPremium
                                  ? HelavioColors.successInk
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.workspace_premium_rounded,
                              color: Color(0xFFFCD34D),
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Konsultasi Dokter Tanpa Batas',
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  authPremium && authUntil != null
                                      ? 'Aktif hingga ${_formatDate(authUntil)}. Perpanjang kapan saja.'
                                      : 'Chat lanjutan, lampiran hasil lab privat, dan riwayat konsultasi tersimpan aman.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white.withValues(alpha: 0.9),
                                    height: 1.4,
                                  ),
                                ),
                              ],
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
          Expanded(
            child: RefreshIndicator(
              color: HelavioColors.tealDark,
              onRefresh: _loadPlans,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                children: [
                  if (_pendingPayment != null) ...[
                    _PendingOrderBanner(
                      payment: _pendingPayment!,
                      onResume: () =>
                          _openPaymentMethods(existingPayment: _pendingPayment),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (!_loading && !_paymentAvailable) ...[
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: HelavioColors.warningSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: HelavioColors.warningInk,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Gateway pembayaran sedang dalam pemeliharaan di server. Coba lagi beberapa saat.',
                              style: TextStyle(
                                fontSize: 12,
                                color: HelavioColors.warningInk,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  const Text(
                    'Pilih Masa Aktif Paket',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: HelavioColors.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final plan in _plans) ...[
                    _PlanCard(
                      plan: plan,
                      selected: plan['key']?.toString() == _selectedPlanKey,
                      onTap: () => setState(
                        () => _selectedPlanKey =
                            plan['key']?.toString() ?? 'quarterly',
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: HelavioColors.cardShadow,
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Keuntungan Akun Premium',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: HelavioColors.ink,
                          ),
                        ),
                        SizedBox(height: 10),
                        _BenefitRow(
                          text: 'Chat lanjutan dengan dokter terverifikasi',
                        ),
                        SizedBox(height: 8),
                        _BenefitRow(
                          text: 'Lampiran foto hasil lab dan obat privat',
                        ),
                        SizedBox(height: 8),
                        _BenefitRow(
                          text: 'Riwayat tersimpan sinkron di web dan mobile',
                        ),
                        SizedBox(height: 8),
                        _BenefitRow(
                          text: 'Masa aktif otomatis bertambah saat diperpanjang',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Pembayaran',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: HelavioColors.muted,
                        ),
                      ),
                      Text(
                        _formatRupiah(selectedAmount),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: HelavioColors.tealDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      key: const ValueKey('premium-continue-button'),
                      onPressed: _openPaymentMethods,
                      style: FilledButton.styleFrom(
                        backgroundColor: HelavioColors.teal,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Pilih Metode Pembayaran',
                        style: TextStyle(
                          fontSize: 14.5,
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
}

class _PendingOrderBanner extends StatelessWidget {
  const _PendingOrderBanner({required this.payment, required this.onResume});

  final Map<String, dynamic> payment;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final planName = payment['plan_name']?.toString() ?? 'Paket Premium';
    final amount = (payment['amount'] as num?)?.toInt() ?? 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HelavioColors.warningSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF59E0B)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.receipt_long_rounded,
            color: HelavioColors.warningInk,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Transaksi Menunggu Pembayaran',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: HelavioColors.warningInk,
                  ),
                ),
                Text(
                  '$planName (${_formatRupiah(amount)})',
                  style: const TextStyle(
                    fontSize: 12,
                    color: HelavioColors.warningInk,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onResume,
            style: TextButton.styleFrom(
              foregroundColor: HelavioColors.warningInk,
            ),
            child: const Text(
              'Lanjutkan',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            Icons.check_rounded,
            size: 17,
            color: HelavioColors.teal,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF233B37),
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.selected,
    required this.onTap,
  });

  final Map<String, dynamic> plan;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = plan['name']?.toString() ?? 'Premium';
    final days = (plan['days'] as num?)?.toInt() ?? 30;
    final amount = (plan['amount'] as num?)?.toInt() ?? 0;
    final description = plan['description']?.toString() ?? '';
    final recommended = plan['recommended'] == true;
    final keyName = plan['key']?.toString() ?? name;

    return InkWell(
      key: ValueKey('premium-plan-$keyName'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEBF6F3) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? HelavioColors.teal : HelavioColors.border,
            width: selected ? 2 : 1,
          ),
          boxShadow: HelavioColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected
                      ? HelavioColors.teal
                      : const Color(0xFF9BB4AE),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: HelavioColors.ink,
                    ),
                  ),
                ),
                if (recommended)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: HelavioColors.teal,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Paling Diminati',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (description.isNotEmpty)
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 12,
                        color: HelavioColors.muted,
                        height: 1.35,
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        _formatRupiah(amount),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: HelavioColors.tealDark,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '/ $days hari',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: HelavioColors.muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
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

String _formatDate(String iso) {
  final parsed = DateTime.tryParse(iso)?.toLocal();
  if (parsed == null) return iso;
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${parsed.day.toString().padLeft(2, '0')} ${months[parsed.month - 1]} ${parsed.year}';
}
