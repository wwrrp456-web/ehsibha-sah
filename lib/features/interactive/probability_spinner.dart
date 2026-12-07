// رسم «القرص الدوّار» التفاعلي (probability_spinner). الدروس: u5l6 (حجر نرد وحدث بسيط)
// و u5l7 (حدث مركّب: قرصين). دوّر وشوف نتيجتك مقابل المتوقع.
// الحساب دوال نقية في [SpinnerMath]، والعشوائية قابلة للحقن للاختبار.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import 'interactive_common.dart';

@immutable
class SpinEvent {
  const SpinEvent(this.name, this.test);

  final String name;

  /// [outcomes]: رقم القطاع اللي طلع لكل قرص.
  final bool Function(List<int> outcomes) test;
}

abstract final class SpinnerMath {
  static const twoPi = 2 * math.pi;

  /// القطاع اللي يشير له السهم (أعلى القرص) لما القرص مدوّر [angle] راديان باتجاه عقارب الساعة.
  static int sectorAt(double angle, int n) {
    final s = twoPi / n;
    var a = (-angle) % twoPi;
    if (a < 0) a += twoPi;
    return (a / s).floor() % n;
  }

  /// زاوية الدوران النهائية لتوقف على [sector] (بإزاحة [offset] 0..1 داخله) بعد [turns] لفّات كاملة من [current].
  static double targetAngle(double current, int sector, int n, {double offset = 0.5, int turns = 4}) {
    final s = twoPi / n;
    final desired = -(sector + offset) * s;
    var delta = (desired - current) % twoPi;
    if (delta < 0) delta += twoPi;
    return current + delta + turns * twoPi;
  }

  static const dieEvents = [
    SpinEvent('زوجي', _isEven),
    SpinEvent('فردي', _isOdd),
    SpinEvent('أكبر من 4', _gt4),
  ];
  static bool _isEven(List<int> o) => (o[0] + 1).isEven;
  static bool _isOdd(List<int> o) => (o[0] + 1).isOdd;
  static bool _gt4(List<int> o) => o[0] + 1 > 4;

  static const compoundEvents = [
    SpinEvent('الاثنتين خضراء', _allGreen),
    SpinEvent('وحدة على الأقل خضراء', _anyGreen),
    SpinEvent('ولا وحدة خضراء', _noneGreen),
  ];
  static bool _allGreen(List<int> o) => o.every((x) => x == 0);
  static bool _anyGreen(List<int> o) => o.any((x) => x == 0);
  static bool _noneGreen(List<int> o) => o.every((x) => x != 0);

  /// عدد النتائج المناسبة والكلية بالعدّ الكامل (فرضاً كل قطاع متساوي).
  static (int, int) expected(List<int> sizes, SpinEvent e) {
    var fav = 0, all = 1;
    for (final s in sizes) {
      all *= s;
    }
    for (var i = 0; i < all; i++) {
      var k = i;
      final o = <int>[];
      for (final s in sizes) {
        o.add(k % s);
        k ~/= s;
      }
      if (e.test(o)) fav++;
    }
    return (fav, all);
  }

  static String _fraction(int n, int d) {
    final g = gcd(n, d);
    final nn = n ~/ g, dd = d ~/ g;
    return dd == 1 ? '$nn' : '$nn/$dd';
  }

  static double percent(int n, int d) => d == 0 ? 0 : n / d * 100;

  /// «3/6 = 1/2 = 50%»
  static String expectedText(int fav, int all) {
    final simple = _fraction(fav, all);
    final raw = '$fav/$all';
    return '$raw ${simple != raw ? '= $simple ' : ''}= ${fmtNum(percent(fav, all), decimals: 1)}%';
  }

  static String resultText(int hits, int total) =>
      total == 0 ? '' : '$hits/$total ≈ ${fmtNum(percent(hits, total), decimals: 0)}%';
}

class ProbabilitySpinnerInteractive extends StatefulWidget {
  const ProbabilitySpinnerInteractive({super.key, required this.lessonId, this.textScale = 1, this.random});

  final String lessonId;
  final double textScale;
  final math.Random? random;

  @override
  State<ProbabilitySpinnerInteractive> createState() => _SpinnerState();
}

class _SpinnerState extends State<ProbabilitySpinnerInteractive> with SingleTickerProviderStateMixin {
  late final bool compound = widget.lessonId == 'u5l7';
  late final math.Random _rng = widget.random ?? math.Random();
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });

  late List<int> sizes = compound ? [2, 2] : [6];
  late List<double> _from = List.filled(sizes.length, 0), _to = List.filled(sizes.length, 0);
  List<int> _pending = [];
  List<int> _last = [];
  int _event = 0, _total = 0, _hits = 0;
  late List<List<int>> _counts = [for (final s in sizes) List.filled(s, 0)];

  List<SpinEvent> get _events => compound ? SpinnerMath.compoundEvents : SpinnerMath.dieEvents;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  double _angle(int i) {
    final t = Curves.easeOutCubic.transform(_ctrl.value);
    return _from[i] + (_to[i] - _from[i]) * t;
  }

  void _record(List<int> outcomes) {
    _total++;
    if (_events[_event].test(outcomes)) _hits++;
    for (var i = 0; i < outcomes.length; i++) {
      _counts[i][outcomes[i]]++;
    }
    _last = outcomes;
  }

  void _spin() {
    if (_ctrl.isAnimating) return;
    final out = [for (final s in sizes) _rng.nextInt(s)];
    _from = [for (var i = 0; i < sizes.length; i++) _to[i]];
    _to = [
      for (var i = 0; i < sizes.length; i++)
        SpinnerMath.targetAngle(_from[i], out[i], sizes[i], offset: 0.2 + 0.6 * _rng.nextDouble(), turns: 3 + _rng.nextInt(3)),
    ];
    _pending = out;
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.value = 1;
      _finish();
      return;
    }
    _ctrl.forward(from: 0);
  }

  void _finish() => setState(() {
        _from = List.of(_to);
        _record(_pending);
      });

  void _spinMany(int times) {
    if (_ctrl.isAnimating) return;
    setState(() {
      for (var k = 0; k < times; k++) {
        _record([for (final s in sizes) _rng.nextInt(s)]);
      }
    });
  }

  void _reset() => setState(() {
        _ctrl.stop();
        _total = 0;
        _hits = 0;
        _last = [];
        _counts = [for (final s in sizes) List.filled(s, 0)];
      });

  @override
  Widget build(BuildContext context) {
    final p = context.colors.interactive;
    final ev = _events[_event];
    final (fav, all) = SpinnerMath.expected(sizes, ev);
    final expected = SpinnerMath.expectedText(fav, all);
    final big = _total == 0 ? expected : SpinnerMath.resultText(_hits, _total);
    final sentence = _total == 0
        ? 'المتوقع لـ"${ev.name}" هو $expected. دوّر وشوف نتيجتك.'
        : 'طلع "${ev.name}" $_hits من $_total رمية. المتوقع $expected، وكل ما زادت الرميات اقتربت النتيجة منه.';
    final sectorColors = <List<Color>>[
      for (var w = 0; w < sizes.length; w++)
        [
          for (var s = 0; s < sizes[w]; s++)
            compound
                ? (s == 0 ? p.handle : p.secondaryStroke)
                : (ev.test([s]) ? p.highlight : p.handle),
        ],
    ];
    final labels = [
      for (var w = 0; w < sizes.length; w++) [for (var s = 0; s < sizes[w]; s++) compound ? (s == 0 ? 'خضراء' : 'غيرها') : '${s + 1}'],
    ];
    return InteractiveShell(
      instruction: 'اختر الحدث ودوّر، وقارن نتيجتك بالمتوقع.',
      canvas: Semantics(
        label: 'قرص دوّار ${compound ? 'مزدوج' : 'بستة قطاعات'}',
        child: InteractiveFrame(
          height: 200,
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) => CustomPaint(
              size: Size.infinite,
              painter: _WheelsPainter(
                angles: [for (var i = 0; i < sizes.length; i++) _angle(i)],
                sizes: sizes,
                colors: sectorColors,
                labels: labels,
                palette: p,
                textStyle: context.type.label,
                surface: Theme.of(context).colorScheme.surface,
              ),
            ),
          ),
        ),
      ),
      controls: [
        Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xxs, children: [
          for (var i = 0; i < _events.length; i++)
            ChoiceChip(
              label: Text(_events[i].name),
              selected: _event == i,
              onSelected: (_) => setState(() {
                _event = i;
                _total = 0;
                _hits = 0;
                _counts = [for (final s in sizes) List.filled(s, 0)];
              }),
            ),
        ]),
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: _spin,
              icon: const Icon(Icons.casino),
              label: Text(compound ? 'دوّر القرصين' : 'دوّر'),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          OutlinedButton(onPressed: () => _spinMany(10), child: const Text('10 مرات')),
          IconButton(tooltip: 'صفّر العدّاد', onPressed: _reset, icon: const Icon(Icons.restart_alt)),
        ]),
        _Tally(counts: _counts, compound: compound, last: _last, total: _total),
      ],
      big: big,
      sentence: sentence,
      textScale: widget.textScale,
    );
  }
}

class _Tally extends StatelessWidget {
  const _Tally({required this.counts, required this.compound, required this.last, required this.total});

  final List<List<int>> counts;
  final bool compound;
  final List<int> last;
  final int total;

  @override
  Widget build(BuildContext context) {
    final style = context.type.label.copyWith(color: Theme.of(context).colorScheme.onSurface);
    final String text;
    if (compound) {
      text = 'الرميات: $total';
    } else {
      text = [for (var i = 0; i < counts[0].length; i++) '${i + 1}: ${counts[0][i]}'].join('   ');
    }
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(text, key: const ValueKey('ix-tally'), textAlign: TextAlign.center, style: style),
    );
  }
}

class _WheelsPainter extends CustomPainter {
  _WheelsPainter({required this.angles, required this.sizes, required this.colors, required this.labels, required this.palette, required this.textStyle, required this.surface});

  final List<double> angles;
  final List<int> sizes;
  final List<List<Color>> colors;
  final List<List<String>> labels;
  final TokenInteractivePalette palette;
  final TextStyle textStyle;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final k = sizes.length;
    final slotW = size.width / k;
    final r = math.min(slotW / 2 - 14, size.height / 2 - 20);
    for (var w = 0; w < k; w++) {
      final c = Offset(slotW * (w + 0.5), size.height / 2 + 8);
      final n = sizes[w];
      final sweep = 2 * math.pi / n;
      for (var s = 0; s < n; s++) {
        final start = -math.pi / 2 + angles[w] + s * sweep;
        final rect = Rect.fromCircle(center: c, radius: r);
        canvas.drawArc(rect, start, sweep, true, Paint()..color = colors[w][s]);
        canvas.drawArc(
            rect,
            start,
            sweep,
            true,
            Paint()
              ..color = surface
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5);
        final mid = start + sweep / 2;
        paintCenteredText(canvas, labels[w][s], c + Offset(math.cos(mid), math.sin(mid)) * (r * (n > 2 ? 0.66 : 0.55)),
            canvasLabelStyle(textStyle, palette, size: n > 2 ? 16 : 12, color: surface));
      }
      canvas.drawCircle(c, 7, Paint()..color = surface);
      // السهم الثابت فوق.
      final tip = c + Offset(0, -r + 6);
      canvas.drawPath(
          Path()
            ..moveTo(tip.dx, tip.dy)
            ..lineTo(tip.dx - 10, tip.dy - 20)
            ..lineTo(tip.dx + 10, tip.dy - 20)
            ..close(),
          Paint()..color = palette.axis);
    }
  }

  @override
  bool shouldRepaint(_WheelsPainter old) => true;
}
