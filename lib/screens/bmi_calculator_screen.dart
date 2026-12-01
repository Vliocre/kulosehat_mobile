import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/helavio_theme.dart';
import 'explore_screen.dart';

/// Figma 2142:903 (Kalkulator BMI - Input) & 2142:904 (Kalkulator BMI - Hasil).
class BmiCalculatorScreen extends StatefulWidget {
  const BmiCalculatorScreen({super.key, this.onOpenArticles});

  final VoidCallback? onOpenArticles;

  @override
  State<BmiCalculatorScreen> createState() => _BmiCalculatorScreenState();
}

class _BmiCalculatorScreenState extends State<BmiCalculatorScreen> {
  bool _isMale = true;
  bool _isKg = true;
  bool _isCm = true;
  double _weightKg = 65;
  double _heightCm = 170;
  int _age = 24;
  bool _showResult = false;

  double get _bmi {
    final meters = _heightCm / 100;
    if (meters <= 0) return 0;
    return _weightKg / (meters * meters);
  }

  double get _minIdealKg {
    final meters = _heightCm / 100;
    return 18.5 * meters * meters;
  }

  double get _maxIdealKg {
    final meters = _heightCm / 100;
    return 24.9 * meters * meters;
  }

  double get _displayWeight => _isKg ? _weightKg : _weightKg * 2.20462;
  double get _displayHeight => _isCm ? _heightCm : _heightCm / 30.48;

  String get _ageStage {
    if (_age < 13) return 'Anak';
    if (_age < 18) return 'Remaja';
    if (_age < 60) return 'Dewasa';
    return 'Lansia';
  }

  (String label, String title, String advice, Color badgeBg, Color badgeFg)
  get _category {
    final v = _bmi;
    if (v < 18.5) {
      return (
        'Berat Badan Kurang',
        'Berat badan perlu ditingkatkan',
        'Perbanyak asupan protein, karbohidrat kompleks, serta jadwal makan teratur dan latihan kekuatan ringan.',
        const Color(0xFFE0F2FE),
        const Color(0xFF0369A1),
      );
    }
    if (v < 25.0) {
      return (
        'Berat Normal',
        'Berat badan kamu ideal',
        'Pertahankan pola makan bergizi seimbang, cukup tidur, dan aktivitas fisik rutin minimal 30 menit sehari.',
        HelavioColors.successSoft,
        HelavioColors.successInk,
      );
    }
    if (v < 30.0) {
      return (
        'Kelebihan Berat Badan',
        'Mulai atur pola makan dan aktivitas',
        'Kurangi minuman manis, perbanyak serat sayur serta buah, dan lakukan olahraga aerobik teratur.',
        HelavioColors.warningSoft,
        HelavioColors.warningInk,
      );
    }
    return (
      'Obesitas',
      'Disarankan konsultasi dokter gizi',
      'Diskusikan rencana penurunan berat badan yang aman bersama dokter untuk menjaga kesehatan jantung dan metabolisme.',
      HelavioColors.dangerSoft,
      HelavioColors.dangerInk,
    );
  }

  Future<void> _calculate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cat = _category.$1;
      await prefs.setString(
        'helavio_last_bmi',
        '${_bmi.toStringAsFixed(1)} ($cat)',
      );
    } catch (_) {}
    if (!mounted) return;
    setState(() => _showResult = true);
  }

  Future<void> _editNumber({
    required String title,
    required String initialValue,
    required ValueChanged<double> onSaved,
  }) async {
    final controller = TextEditingController(text: initialValue);
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = double.tryParse(
                controller.text.trim().replaceAll(',', '.'),
              );
              if (parsed != null && parsed > 0) {
                Navigator.pop(ctx, parsed);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && mounted) {
      setState(() => onSaved(result));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HelavioColors.canvas,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: _showResult ? _buildResultView() : _buildInputView(),
      ),
    );
  }

  Widget _buildInputView() {
    return ListView(
      key: const ValueKey('bmi-input-view'),
      padding: const EdgeInsets.only(bottom: 104),
      children: [
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: HelavioColors.headerGradient,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
          ),
          child: const SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 34),
              child: Column(
                children: [
                  Text(
                    'Kalkulator BMI',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Kenali tubuhmu, mulai dari langkah kecil.',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFFD5F2EC)),
                  ),
                ],
              ),
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _GenderCard(
                        label: 'Laki-Laki',
                        selected: _isMale,
                        icon: Icons.male_rounded,
                        onTap: () => setState(() => _isMale = true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _GenderCard(
                        label: 'Perempuan',
                        selected: !_isMale,
                        icon: Icons.female_rounded,
                        onTap: () => setState(() => _isMale = false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            _buildWeightCard(),
                            const SizedBox(height: 12),
                            _buildAgeCard(),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: _buildHeightCard()),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    key: const ValueKey('bmi-calculate-button'),
                    onPressed: _calculate,
                    style: FilledButton.styleFrom(
                      backgroundColor: HelavioColors.tealDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Hitung BMI Sekarang',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: HelavioColors.muted,
                    ),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Ketuk angka untuk ketik manual, atau geser pengukur tinggi.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: HelavioColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeightCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: HelavioColors.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'Berat',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: HelavioColors.ink,
                ),
              ),
              const Spacer(),
              _UnitToggle(
                first: 'KG',
                second: 'LB',
                firstActive: _isKg,
                onChanged: (v) => setState(() => _isKg = v),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => _editNumber(
              title: _isKg ? 'Berat Badan (kg)' : 'Berat Badan (lb)',
              initialValue: _displayWeight.round().toString(),
              onSaved: (val) {
                final kg = _isKg ? val : val / 2.20462;
                _weightKg = kg.clamp(20, 250);
              },
            ),
            child: Column(
              children: [
                Text(
                  _displayWeight.round().toString(),
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: HelavioColors.ink,
                    height: 1.05,
                  ),
                ),
                Text(
                  _isKg ? 'kg' : 'lb',
                  style: const TextStyle(
                    fontSize: 12,
                    color: HelavioColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StepButton(
                  icon: Icons.remove_rounded,
                  filled: false,
                  onTap: () => setState(
                    () => _weightKg = (_weightKg - 1).clamp(20, 250),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StepButton(
                  icon: Icons.add_rounded,
                  filled: true,
                  onTap: () => setState(
                    () => _weightKg = (_weightKg + 1).clamp(20, 250),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAgeCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: HelavioColors.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'Usia',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: HelavioColors.ink,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: HelavioColors.softTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _ageStage,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: HelavioColors.tealDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () => _editNumber(
              title: 'Usia (tahun)',
              initialValue: '$_age',
              onSaved: (val) => _age = val.round().clamp(5, 110),
            ),
            child: Column(
              children: [
                Text(
                  '$_age',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: HelavioColors.ink,
                    height: 1.05,
                  ),
                ),
                const Text(
                  'tahun',
                  style: TextStyle(fontSize: 12, color: HelavioColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StepButton(
                  icon: Icons.remove_rounded,
                  filled: false,
                  onTap: () => setState(() => _age = (_age - 1).clamp(5, 110)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StepButton(
                  icon: Icons.add_rounded,
                  filled: true,
                  onTap: () => setState(() => _age = (_age + 1).clamp(5, 110)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeightCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: HelavioColors.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'Tinggi',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: HelavioColors.ink,
                ),
              ),
              const Spacer(),
              _UnitToggle(
                first: 'CM',
                second: 'FT',
                firstActive: _isCm,
                onChanged: (v) => setState(() => _isCm = v),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _editNumber(
                      title: _isCm ? 'Tinggi Badan (cm)' : 'Tinggi Badan (ft)',
                      initialValue: _isCm
                          ? _heightCm.round().toString()
                          : _displayHeight.toStringAsFixed(1),
                      onSaved: (val) {
                        final cm = _isCm ? val : val * 30.48;
                        _heightCm = cm.clamp(100, 230);
                      },
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _isCm
                              ? _heightCm.round().toString()
                              : _displayHeight.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: HelavioColors.ink,
                          ),
                        ),
                        Text(
                          _isCm ? 'cm' : 'ft',
                          style: const TextStyle(
                            fontSize: 12,
                            color: HelavioColors.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Ketuk ubah',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: HelavioColors.teal,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  width: 44,
                  child: RotatedBox(
                    quarterTurns: 3,
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: HelavioColors.tealDark,
                        inactiveTrackColor: HelavioColors.softTint,
                        thumbColor: HelavioColors.tealDark,
                        trackHeight: 6,
                      ),
                      child: Slider(
                        min: 100,
                        max: 230,
                        value: _heightCm.clamp(100, 230),
                        onChanged: (v) => setState(() => _heightCm = v),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultView() {
    final (label, title, advice, badgeBg, badgeFg) = _category;
    final minIdeal = _minIdealKg.toStringAsFixed(1).replaceAll('.', ',');
    final maxIdeal = _maxIdealKg.toStringAsFixed(1).replaceAll('.', ',');

    return ListView(
      key: const ValueKey('bmi-result-view'),
      padding: const EdgeInsets.only(bottom: 104),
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
              padding: const EdgeInsets.fromLTRB(10, 10, 16, 30),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => setState(() => _showResult = false),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                  const Expanded(
                    child: Column(
                      children: [
                        Text(
                          'Hasil BMI',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Ringkasan indeks massa tubuhmu',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFFD5F2EC),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: HelavioColors.cardShadow,
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        width: 210,
                        height: 112,
                        child: CustomPaint(
                          painter: _BmiGaugePainter(bmi: _bmi),
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Text(
                              _bmi.toStringAsFixed(1),
                              key: const ValueKey('bmi-result-score'),
                              style: const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                color: HelavioColors.ink,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: badgeFg,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _BmiRangeRow(
                        dotColor: HelavioColors.teal,
                        title: 'Normal (18.5 - 24.9)',
                        range: '$minIdeal - $maxIdeal kg',
                        highlighted: _bmi >= 18.5 && _bmi < 25,
                      ),
                      _BmiRangeRow(
                        dotColor: const Color(0xFF3B82F6),
                        title: 'Berat Badan Kurang',
                        range: '< $minIdeal kg',
                        highlighted: _bmi < 18.5,
                      ),
                      _BmiRangeRow(
                        dotColor: const Color(0xFFF59E0B),
                        title: 'Kelebihan Berat Badan',
                        range:
                            '$maxIdeal - ${(29.9 * math.pow(_heightCm / 100, 2)).toStringAsFixed(1).replaceAll('.', ',')} kg',
                        highlighted: _bmi >= 25 && _bmi < 30,
                      ),
                      _BmiRangeRow(
                        dotColor: HelavioColors.danger,
                        title: 'Obesitas',
                        range:
                            '> ${(29.9 * math.pow(_heightCm / 100, 2)).toStringAsFixed(1).replaceAll('.', ',')} kg',
                        highlighted: _bmi >= 30,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _ResultStatBox(
                      label: 'Tinggi',
                      value: '${_heightCm.round()} cm',
                    ),
                    const SizedBox(width: 8),
                    _ResultStatBox(
                      label: 'Berat',
                      value: '${_weightKg.round()} kg',
                    ),
                    const SizedBox(width: 8),
                    _ResultStatBox(
                      label: 'Ideal',
                      value: '${_minIdealKg.round()} - ${_maxIdealKg.round()} kg',
                      highlighted: true,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: HelavioColors.headerGradient,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.lightbulb_outline_rounded,
                            color: Color(0xFFFDE68A),
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        advice,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFD5F2EC),
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () {
                          if (widget.onOpenArticles != null) {
                            widget.onOpenArticles!();
                          } else {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const ExploreScreen(),
                              ),
                            );
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: HelavioColors.tealDark,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Cari artikel terkait ->',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => setState(() => _showResult = false),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: HelavioColors.tealDark,
                    side: const BorderSide(color: HelavioColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text(
                    'Hitung Ulang',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _GenderCard extends StatelessWidget {
  const _GenderCard({
    required this.label,
    required this.selected,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? HelavioColors.tealDark : HelavioColors.border,
            width: selected ? 1.8 : 1,
          ),
          boxShadow: HelavioColors.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: selected
                    ? HelavioColors.tealDark
                    : HelavioColors.softTint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: selected ? Colors.white : HelavioColors.muted,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: HelavioColors.ink,
                    ),
                  ),
                  Text(
                    selected ? 'Dipilih' : 'Ketuk pilih',
                    style: TextStyle(
                      fontSize: 11,
                      color: selected
                          ? HelavioColors.tealDark
                          : HelavioColors.muted,
                    ),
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

class _UnitToggle extends StatelessWidget {
  const _UnitToggle({
    required this.first,
    required this.second,
    required this.firstActive,
    required this.onChanged,
  });

  final String first;
  final String second;
  final bool firstActive;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: HelavioColors.softTint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _pill(first, firstActive, () => onChanged(true)),
          _pill(second, !firstActive, () => onChanged(false)),
        ],
      ),
    );
  }

  Widget _pill(String text, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: active ? HelavioColors.tealDark : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: active ? Colors.white : HelavioColors.muted,
          ),
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          color: filled ? HelavioColors.tealDark : HelavioColors.softTint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          size: 18,
          color: filled ? Colors.white : HelavioColors.tealDark,
        ),
      ),
    );
  }
}

class _BmiRangeRow extends StatelessWidget {
  const _BmiRangeRow({
    required this.dotColor,
    required this.title,
    required this.range,
    required this.highlighted,
  });

  final Color dotColor;
  final String title;
  final String range;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: highlighted ? FontWeight.w800 : FontWeight.w500,
                color: highlighted ? HelavioColors.tealDark : HelavioColors.ink,
              ),
            ),
          ),
          Text(
            range,
            style: TextStyle(
              fontSize: 12,
              fontWeight: highlighted ? FontWeight.w800 : FontWeight.w600,
              color: highlighted ? HelavioColors.tealDark : HelavioColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultStatBox extends StatelessWidget {
  const _ResultStatBox({
    required this.label,
    required this.value,
    this.highlighted = false,
  });

  final String label;
  final String value;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: highlighted ? HelavioColors.softTint : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: HelavioColors.cardShadow,
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: HelavioColors.muted),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: highlighted ? HelavioColors.tealDark : HelavioColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BmiGaugePainter extends CustomPainter {
  _BmiGaugePainter({required this.bmi});

  final double bmi;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 10);
    final radius = size.width * 0.43;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final segments = [
      (math.pi, 0.24 * math.pi, const Color(0xFF3B82F6)),
      (math.pi + 0.26 * math.pi, 0.28 * math.pi, HelavioColors.teal),
      (math.pi + 0.56 * math.pi, 0.20 * math.pi, const Color(0xFFF59E0B)),
      (math.pi + 0.78 * math.pi, 0.22 * math.pi, HelavioColors.danger),
    ];

    for (final seg in segments) {
      final paint = Paint()
        ..color = seg.$3
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, seg.$1, seg.$2, false, paint);
    }

    final normalized = ((bmi - 14) / (36 - 14)).clamp(0.0, 1.0);
    final angle = math.pi + normalized * math.pi;
    final dotPos = Offset(
      center.dx + radius * math.cos(angle),
      center.dy + radius * math.sin(angle),
    );
    canvas.drawCircle(dotPos, 9, Paint()..color = Colors.white);
    canvas.drawCircle(dotPos, 6, Paint()..color = HelavioColors.tealDark);
  }

  @override
  bool shouldRepaint(covariant _BmiGaugePainter oldDelegate) =>
      oldDelegate.bmi != bmi;
}
