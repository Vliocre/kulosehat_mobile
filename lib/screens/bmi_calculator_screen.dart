import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../widgets/figma_loading_indicator.dart';
import 'explore_screen.dart';

/// Figma frames 234:173, 214:823, 214:809 and 234:108 (393 × 852).
/// The parent owns the 56px navigation; this screen owns the 796px body.
class BmiCalculatorScreen extends StatefulWidget {
  const BmiCalculatorScreen({super.key});

  @override
  State<BmiCalculatorScreen> createState() => _BmiCalculatorScreenState();
}

class _BmiCalculatorScreenState extends State<BmiCalculatorScreen> {
  static const _ink = Color(0xFF005C4F);
  static const _teal = Color(0xFF00937F);
  static const _heightTrackLength = 273.0;
  static const _heightThumbLength = 31.0;
  static const _heightThumbTravel = _heightTrackLength - _heightThumbLength;
  // Track starts 15 design pixels below the gesture area's top edge.
  static const _heightThumbStartCenter = 15 + _heightThumbLength / 2;
  double _height = 200, _weight = 200;
  int _age = 18;
  bool _male = true, _kg = true, _cm = true;
  bool _result = false, _calculating = false;

  double get _bmi => _weight / math.pow(_height / 100, 2);
  int get _category => _bmi < 18.5
      ? 0
      : _bmi < 25
      ? 1
      : _bmi < 30
      ? 2
      : 3;
  static const _names = [
    'Berat Badan Kurang',
    'Normal',
    'Kelebihan Berat Badan',
    'Obesitas',
  ];
  static const _colors = [
    Color(0xFF6380FF),
    Color(0xFF15FF24),
    Color(0xFFBDFF59),
    Color(0xFFFF4B4E),
  ];

  String _number(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);
  String get _weightText => _number(_kg ? _weight : _weight * 2.2046226218);
  String get _heightText =>
      _cm ? _number(_height) : (_height / 30.48).toStringAsFixed(2);

  Future<void> _edit(String field) async {
    final isWeight = field == 'weight', isHeight = field == 'height';
    final title = isWeight
        ? 'Berat badan'
        : isHeight
        ? 'Tinggi badan'
        : 'Usia';
    final unit = isWeight
        ? (_kg ? 'kg' : 'lb')
        : isHeight
        ? (_cm ? 'cm' : 'ft')
        : 'tahun';
    final controller = TextEditingController(
      text: isWeight
          ? _weightText
          : isHeight
          ? _heightText
          : '$_age',
    );
    String? error;
    final route = DialogRoute<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) {
          void save() {
            final parsed = double.tryParse(
              controller.text.trim().replaceAll(',', '.'),
            );
            final metric = parsed == null
                ? null
                : isWeight
                ? parsed / (_kg ? 1 : 2.2046226218)
                : isHeight
                ? parsed * (_cm ? 1 : 30.48)
                : parsed;
            final valid =
                metric != null &&
                metric.isFinite &&
                (isWeight
                    ? metric >= 20 && metric <= 300
                    : isHeight
                    ? metric >= 100 && metric <= 250
                    : metric >= 18 &&
                          metric <= 120 &&
                          metric == metric.roundToDouble());
            if (!valid) {
              update(
                () => error = isWeight
                    ? 'Masukkan berat setara 20–300 kg.'
                    : isHeight
                    ? 'Masukkan tinggi setara 100–250 cm.'
                    : 'Kalkulator BMI dewasa: usia 18–120 tahun.',
              );
              return;
            }
            Navigator.pop(dialogContext, metric);
          }

          return AlertDialog(
            title: Text(title),
            content: TextField(
              key: const ValueKey('bmi-edit-input'),
              controller: controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(suffixText: unit, errorText: error),
              onSubmitted: (_) => save(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Batal'),
              ),
              TextButton(onPressed: save, child: const Text('Simpan')),
            ],
          );
        },
      ),
    );
    final value = await Navigator.of(context).push(route);
    await route.completed;
    controller.dispose();
    if (!mounted || value == null) return;
    setState(() {
      if (isWeight) {
        _weight = value;
      } else if (isHeight) {
        _height = value;
      } else {
        _age = value.toInt();
      }
    });
  }

  Future<void> _calculate() async {
    if (_calculating) return;
    setState(() => _calculating = true);
    final navigator = Navigator.of(context, rootNavigator: true);
    final route = DialogRoute<void>(
      context: context,
      useSafeArea: false,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: .51),
      builder: (context) => PopScope(
        canPop: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = math.min(constraints.maxWidth / 393, 1.5);
            return Stack(
              children: [
                Positioned(
                  left: (constraints.maxWidth - 393 * scale) / 2 + 166 * scale,
                  top: 334 * scale,
                  width: 65 * scale,
                  height: 65 * scale,
                  child: const FittedBox(
                    child: FigmaLoadingIndicator(key: ValueKey('bmi-loading')),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
    navigator.push(route);
    // BMI is calculated locally; this brief presentation never waits on the API.
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (route.isActive) navigator.removeRoute(route);
    if (!mounted) return;
    setState(() {
      _calculating = false;
      _result = true;
    });
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final scale = math.min(constraints.maxWidth / 393, 1.5);
        final inset = MediaQuery.paddingOf(context).top / scale;
        final designHeight = math.max(
          760.0 + inset,
          constraints.maxHeight / scale,
        );
        return ColoredBox(
          color: const Color(0xFFF3F8F7),
          child: SingleChildScrollView(
            child: SizedBox(
              width: constraints.maxWidth,
              height: designHeight * scale,
              child: FittedBox(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 393,
                  height: designHeight,
                  child: DefaultTextStyle(
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      color: _ink,
                      fontSize: 14,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 0,
                          height: 164 + inset,
                          child: Container(
                            decoration: const BoxDecoration(
                              borderRadius: BorderRadius.vertical(
                                bottom: Radius.circular(30),
                              ),
                              gradient: LinearGradient(
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft,
                                colors: [Color(0xFF0F796B), Color(0xFF19B5A1)],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0x40000000),
                                  offset: Offset(0, 3),
                                  blurRadius: 8.7,
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          top: inset,
                          height: 69,
                          child: const Center(
                            child: Text(
                              'Kalkulator BMI',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          top: inset,
                          width: 393,
                          height: 760,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: _result
                                ? [
                                    _surface(18, 106, 357, 292),
                                    ..._resultWidgets(),
                                    _intro(true),
                                  ]
                                : [
                                    _intro(false),
                                    ..._inputWidgets().map((widget) {
                                      final p = widget as Positioned;
                                      return Positioned(
                                        left: p.left! - 5,
                                        top: p.top! - 20,
                                        width: p.width,
                                        height: p.height,
                                        child: p.child,
                                      );
                                    }),
                                  ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );

  List<Widget> _inputWidgets() => [
    _surface(23, 240, 176, 154),
    _surface(23, 416, 176, 158),
    _surface(217, 240, 166, 334),
    ..._gender(true, 28),
    ..._gender(false, 228),
    _text('Berat', 77, 262, 14),
    _text('Usia', 80, 460, 14),
    _text('Tinggi', 281, 262, 14),
    _at(
      45,
      286,
      94,
      52,
      _tap(
        'weight',
        'Ubah berat badan',
        () => _edit('weight'),
        Center(child: Text(_weightText, style: const TextStyle(fontSize: 36))),
      ),
    ),
    _at(
      44,
      484,
      96,
      52,
      _tap(
        'age',
        'Ubah usia',
        () => _edit('age'),
        Center(child: Text('$_age', style: const TextStyle(fontSize: 36))),
      ),
    ),
    _box(140, 290, 2, 44, const Color(0xFF8C8C8C), 3),
    _box(139, 488, 2, 44, const Color(0xFF8C8C8C), 3),
    _at(
      140,
      288,
      48,
      48,
      _tap('weight-plus', 'Tambah berat badan', () {
        setState(
          () => _weight = math.min(300, _weight + (_kg ? 1 : 1 / 2.2046226218)),
        );
      }, Center(child: _svg('plus', 24, 24))),
    ),
    _at(
      139,
      486,
      48,
      48,
      _tap('age-plus', 'Tambah usia', () {
        setState(() => _age = math.min(120, _age + 1));
      }, Center(child: _svg('plus', 24, 24))),
    ),
    _units(64, 343, 'KG', 'LB', _kg, (value) => setState(() => _kg = value)),
    _at(
      240,
      383,
      96,
      52,
      _tap(
        'height',
        'Ubah tinggi badan',
        () => _edit('height'),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(_heightText, style: TextStyle(fontSize: _cm ? 36 : 30)),
        ),
      ),
    ),
    _text(
      _cm ? 'CM' : 'FT',
      240,
      431,
      14,
      color: const Color(0xFF7D7D7D),
      weight: FontWeight.w500,
    ),
    _units(240, 508, 'CM', 'FT', _cm, (value) => setState(() => _cm = value)),
    _box(
      343,
      279,
      15,
      _heightTrackLength,
      _teal,
      11,
      key: const ValueKey('bmi-height-track'),
    ),
    for (final y in [287.0, 374.0, 459.0, 544.0]) _asset('tick', 366, y, 10, 1),
    _box(
      340,
      279 + (250 - _height) / 150 * _heightThumbTravel,
      21,
      _heightThumbLength,
      const Color(0xFF00D9BB),
      11,
      key: const ValueKey('bmi-height-thumb'),
    ),
    _at(
      327,
      264,
      48,
      303,
      Semantics(
        label: 'Tinggi badan',
        value: '${_number(_height)} cm',
        increasedValue: '${_number(math.min(250, _height + 1))} cm',
        decreasedValue: '${_number(math.max(100, _height - 1))} cm',
        onIncrease: () => setState(() => _height = math.min(250, _height + 1)),
        onDecrease: () => setState(() => _height = math.max(100, _height - 1)),
        child: GestureDetector(
          key: const ValueKey('bmi-height-slider'),
          behavior: HitTestBehavior.opaque,
          onVerticalDragUpdate: (details) => _slide(details.localPosition.dy),
          onTapDown: (details) => _slide(details.localPosition.dy),
        ),
      ),
    ),
    _button('Hitung Sekarang', 28, 608, 350, 58, 20, 18, _calculate),
    _at(
      37,
      689,
      332,
      48,
      const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.touch_app_outlined, size: 20, color: Color(0xFF64958C)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Ketuk angka untuk mengubah data.\nGeser pengukur untuk menyesuaikan tinggi.',
              style: TextStyle(
                fontSize: 11,
                height: 1.5,
                color: Color(0xFF6C8983),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    ),
  ];

  void _slide(double y) => setState(
    () => _height =
        (250 - (y - _heightThumbStartCenter) / _heightThumbTravel * 150)
            .clamp(100, 250)
            .roundToDouble(),
  );

  Widget _intro(bool result) => _at(
    24,
    65,
    345,
    26,
    Text(
      result
          ? 'Ringkasan tubuhmu, dalam satu pandangan.'
          : 'Kenali tubuhmu. Mulai dari langkah kecil.',
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: Color(0xFFD7F5EE),
      ),
    ),
  );

  Widget _surface(double x, double y, double width, double height) => _at(
    x,
    y,
    width,
    height,
    DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE0EEE9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0F796B),
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ],
      ),
    ),
  );

  List<Widget> _gender(bool male, double x) {
    final selected = male == _male;
    return [
      _at(
        x,
        119,
        150,
        94,
        Semantics(
          selected: selected,
          child: _tap(
            male ? 'male' : 'female',
            male ? 'Laki-Laki' : 'Perempuan',
            () => setState(() => _male = male),
            AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: selected ? const Color(0xFFE4F8F2) : Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: selected
                      ? const Color(0xFF19B5A1)
                      : const Color(0xFFE0EEE9),
                  width: selected ? 2 : 1,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x120F796B),
                    blurRadius: 16,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        male ? Icons.male_rounded : Icons.female_rounded,
                        size: 30,
                        color: selected ? _ink : const Color(0xFF879E99),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          male ? 'Laki-Laki' : 'Perempuan',
                          style: TextStyle(
                            fontSize: 12,
                            color: selected ? _ink : const Color(0xFF879E99),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (selected)
                    const Positioned(
                      right: 0,
                      top: 8,
                      child: Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: Color(0xFF19B5A1),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ];
  }

  List<Widget> _resultWidgets() {
    final normal = _category == 1;
    // The two supplied result frames use different arc assets.
    final angle = normal
        ? -16.73
        : _category == 3
        ? 68.09
        : _category == 2
        ? 35.0
        : -65.0;
    final pointerCenter = normal
        ? const Offset(179.195, 178.9565)
        : _category == 3
        ? const Offset(270.8425, 230.0715)
        : _category == 2
        ? const Offset(244, 184)
        : const Offset(124, 225);
    final rows = _category >= 2 ? [3, 2, 1] : [2, 1, 0];
    return [
      _asset(normal ? 'gauge_normal' : 'gauge_full', 72, 128, 249, 249),
      _at(
        pointerCenter.dx - 41.299 / 2,
        pointerCenter.dy - 58.501 / 2,
        41.299,
        58.501,
        Transform.rotate(
          angle: angle * math.pi / 180,
          child: Stack(
            children: [_asset('pointer', 5.199, 8.249, 30.9013, 35.6284)],
          ),
        ),
      ),
      _at(
        100,
        213,
        193,
        48,
        Text(
          _bmi.toStringAsFixed(1),
          key: const ValueKey('bmi-score'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 40, color: Colors.black),
        ),
      ),
      for (int i = 0; i < rows.length; i++)
        ..._categoryRow(rows[i], 285 + i * 38.0),
      _button(
        'Hitung ulang',
        78,
        420,
        241,
        41,
        16,
        16,
        () => setState(() => _result = false),
      ),
      _surface(26, 484, 162, 78),
      _surface(205, 484, 162, 78),
      _at(
        38,
        497,
        138,
        18,
        const Center(
          child: Text(
            'Tinggi badan',
            style: TextStyle(
              fontSize: 11,
              color: Color(0xFF6C8983),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
      _at(
        217,
        497,
        138,
        18,
        const Center(
          child: Text(
            'Berat badan',
            style: TextStyle(
              fontSize: 11,
              color: Color(0xFF6C8983),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
      _at(
        38,
        520,
        138,
        28,
        Center(
          child: Text(
            '${_number(_height)} cm',
            style: const TextStyle(fontSize: 20),
          ),
        ),
      ),
      _at(
        217,
        520,
        138,
        28,
        Center(
          child: Text(
            '${_number(_weight)} kg',
            style: const TextStyle(fontSize: 20),
          ),
        ),
      ),
      _box(75, normal ? 604 : 602, 247, 118, const Color(0xFF48BAAA), 56),
      _at(
        75,
        688,
        247,
        36,
        _tap(
          'articles',
          'Cari artikel terkait',
          () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ExploreScreen(
                  initialQuery: _category == 3 ? 'obesitas' : 'berat badan',
                ),
              ),
            );
          },
          const Center(
            child: Text(
              'Cari artikel terkait',
              style: TextStyle(fontSize: 13, color: Colors.white),
            ),
          ),
        ),
      ),
      _asset('advice', -11, 585, 412, 103),
      _box(28, 601, 32, 32, Colors.white, 6),
      _asset('lamp', 29, 603, 29, 29),
      _text(
        _names[_category],
        72,
        601,
        11,
        color: Colors.white,
        weight: FontWeight.w600,
      ),
      _at(
        72,
        620,
        310,
        65,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final line in _advice.split('\n'))
              SizedBox(
                height: 13,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    line,
                    maxLines: 1,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      height: 1.18,
                      fontWeight: FontWeight.w500,
                      fontVariations: [FontVariation('wght', 500)],
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ];
  }

  String get _advice => switch (_category) {
    1 =>
      'Berat badan kamu berada dalam rentang normal.\nPertahankan pola makan bergizi seimbang, cukup istirahat,\ndan lakukan aktivitas fisik secara rutin agar kondisi\ntubuh tetap sehat.',
    3 =>
      'Berat badan kamu berada dalam kategori obesitas.\nPerhatikan pola makan, aktivitas fisik, dan kebiasaan\nsehari-hari untuk membantu mencapai berat badan yang\nlebih sehat.',
    2 =>
      'Berat badan kamu berada di atas rentang normal.\nJaga pola makan bergizi seimbang dan lakukan aktivitas\nfisik secara rutin. Konsultasikan kebutuhanmu dengan\ntenaga kesehatan.',
    _ =>
      'Berat badan kamu berada di bawah rentang normal.\nCukupi asupan gizi seimbang dan konsultasikan kebutuhan\nnutrisimu dengan tenaga kesehatan untuk mencapai\nberat badan yang sehat.',
  };

  List<Widget> _categoryRow(int category, double y) {
    final active = category == _category;
    final textColor = active ? Colors.white : const Color(0xFFC2C2C2);
    final m2 = math.pow(_height / 100, 2);
    String kg(double bmi) => (bmi * m2).toStringAsFixed(1).replaceAll('.', ',');
    final range = switch (category) {
      0 => '< ${kg(18.5)} kg',
      1 => '${kg(18.5)} – ${kg(25)} kg',
      2 => '${kg(25)} – ${kg(30)} kg',
      _ => '≥ ${kg(30)} kg',
    };
    return [
      if (active) _box(96, y, 205, 31, _colors[category], 15),
      _at(
        106,
        y + 7,
        16,
        16,
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active
                ? Colors.transparent
                : _colors[category].withValues(alpha: .6),
            border: active ? Border.all(color: Colors.white, width: 2) : null,
          ),
        ),
      ),
      _text(
        _names[category],
        132,
        y + 9,
        category == 2 || category == 0 ? 9 : 10,
        color: textColor,
        weight: FontWeight.w600,
      ),
      _at(
        227,
        y + 11,
        60,
        12,
        Text(
          range,
          textAlign: TextAlign.right,
          style: TextStyle(
            fontSize: 7,
            color: textColor,
            fontWeight: FontWeight.w500,
            fontVariations: const [FontVariation('wght', 500)],
          ),
        ),
      ),
    ];
  }

  Widget _units(
    double x,
    double y,
    String a,
    String b,
    bool first,
    ValueChanged<bool> change,
  ) => _at(
    x,
    y - 12,
    64,
    41,
    Stack(
      children: [
        Positioned(
          left: 0,
          top: 12,
          width: 64,
          height: 17,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFF00D3B6),
              borderRadius: BorderRadius.circular(9),
            ),
          ),
        ),
        Positioned(
          left: first ? 0 : 32,
          top: 12,
          width: 32,
          height: 17,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _ink,
              borderRadius: BorderRadius.circular(9),
            ),
          ),
        ),
        Row(
          children: [
            for (final item in [a, b])
              Expanded(
                child: _tap(
                  'unit-$item',
                  item,
                  () => change(item == a),
                  Center(
                    child: Text(
                      item,
                      style: const TextStyle(fontSize: 10, color: Colors.white),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );

  Widget _button(
    String label,
    double x,
    double y,
    double w,
    double h,
    double radius,
    double size,
    VoidCallback onTap,
  ) => _at(
    x,
    y,
    w,
    h,
    _tap(
      label,
      label,
      onTap,
      Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: const [
            BoxShadow(
              color: Color(0x250F796B),
              blurRadius: 18,
              offset: Offset(0, 7),
            ),
          ],
          gradient: LinearGradient(
            colors: _result
                ? const [Color(0xFF00BEA4), Color(0xFF00B299)]
                : const [Color(0xFF138D7D), Color(0xFF009A85)],
          ),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: size, color: Colors.white),
        ),
      ),
    ),
  );

  Widget _tap(String key, String label, VoidCallback onTap, Widget child) =>
      Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          key: ValueKey('bmi-$key'),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: child,
        ),
      );

  Widget _at(double x, double y, double w, double h, Widget child) =>
      Positioned(left: x, top: y, width: w, height: h, child: child);

  Widget _svg(String asset, double w, double h, {Color? tint}) =>
      SvgPicture.asset(
        'assets/figma/bmi_$asset.svg',
        width: w,
        height: h,
        colorFilter: tint == null
            ? null
            : ColorFilter.mode(tint, BlendMode.srcIn),
      );

  Widget _asset(
    String name,
    double x,
    double y,
    double w,
    double h, {
    Color? tint,
  }) => _at(x, y, w, h, _svg(name, w, h, tint: tint));

  Widget _box(
    double x,
    double y,
    double w,
    double h,
    Color color,
    double radius, {
    Key? key,
  }) => _at(
    x,
    y,
    w,
    h,
    DecoratedBox(
      key: key,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    ),
  );

  Widget _text(
    String text,
    double x,
    double y,
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w700,
  }) => Positioned(
    left: x,
    top: y,
    child: Text(
      text,
      style: TextStyle(
        fontSize: size,
        color: color,
        fontWeight: weight,
        fontVariations: [FontVariation('wght', weight.value.toDouble())],
      ),
    ),
  );
}
