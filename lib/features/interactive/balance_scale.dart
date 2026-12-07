// رسم «الميزان» التفاعلي (balance_scale). الدروس: u3l4 (خطوة)، u3l5 (خطوتين)،
// u3l6 (المتغير في الطرفين). المتعلّم يجرّب قيمة للمتغير والميزان يميل أو يتعادل.
// الحساب دوال نقية في [BalanceMath]، والرسم CustomPainter.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import 'interactive_common.dart';

/// معادلة من الشكل p·v + c = q·v + d.
@immutable
class BalanceEquation {
  const BalanceEquation(this.text, this.v, this.p, this.c, this.q, this.d, this.max);

  final String text;
  final String v;
  final int p, c, q, d;

  /// أقصى قيمة على المنزلق.
  final int max;
}

abstract final class BalanceMath {
  static const presets = <String, List<BalanceEquation>>{
    'u3l4': [
      BalanceEquation('x + 12 = 50', 'x', 1, 12, 0, 50, 60),
      BalanceEquation('x - 7 = 15', 'x', 1, -7, 0, 15, 40),
      BalanceEquation('3x = 21', 'x', 3, 0, 0, 21, 12),
    ],
    'u3l5': [
      BalanceEquation('2x + 10 = 34', 'x', 2, 10, 0, 34, 20),
      BalanceEquation('3x - 5 = 16', 'x', 3, -5, 0, 16, 12),
      BalanceEquation('4x + 3 = 27', 'x', 4, 3, 0, 27, 12),
    ],
    'u3l6': [
      BalanceEquation('200 + 50m = 80m', 'm', 50, 200, 80, 0, 12),
      BalanceEquation('5x + 4 = 3x + 10', 'x', 5, 4, 3, 10, 10),
      BalanceEquation('7y = 2y + 20', 'y', 7, 0, 2, 20, 10),
    ],
  };

  static List<BalanceEquation> forLesson(String lessonId) => presets[lessonId] ?? presets['u3l4']!;

  static int lhs(BalanceEquation e, int x) => e.p * x + e.c;
  static int rhs(BalanceEquation e, int x) => e.q * x + e.d;

  /// الحل الصحيح (عدد صحيح) أو null.
  static int? solution(BalanceEquation e) {
    final k = e.p - e.q;
    if (k == 0 || (e.d - e.c) % k != 0) return null;
    return (e.d - e.c) ~/ k;
  }

  /// الحل بالضبط (ممكن كسري، مثل 6.67) أو null لو ما له حل واحد.
  static double? exactSolution(BalanceEquation e) {
    final k = e.p - e.q;
    return k == 0 ? null : (e.d - e.c) / k;
  }

  /// -1: الأيسر أثقل، 1: الأيمن أثقل، 0: متعادل.
  static int heavier(BalanceEquation e, int x) => (rhs(e, x) - lhs(e, x)).sign;

  static String relation(BalanceEquation e, int x) {
    final l = lhs(e, x), r = rhs(e, x);
    return '$l ${l < r ? '<' : (l > r ? '>' : '=')} $r';
  }

  static String sentence(BalanceEquation e, int x) {
    final diff = lhs(e, x) - rhs(e, x);
    if (diff == 0) return 'الميزان متعادل! ${e.v} = $x هو الحل.';
    final k = e.p - e.q;
    final smaller = (diff * k) > 0;
    final side = diff > 0 ? 'الأيسر' : 'الأيمن';
    final base = 'الطرف $side أثقل. جرّب ${smaller ? 'تصغّر' : 'تكبّر'} قيمة ${e.v}.';
    final sol = exactSolution(e);
    if (sol != null && sol != sol.roundToDouble() && (x == sol.floor() || x == sol.ceil())) {
      return '$base الحل بين ${sol.floor()} و${sol.ceil()}: تقريباً ${fmtNum(sol)}.';
    }
    return base;
  }

  /// زاوية ميل العارضة (راديان): الأثقل ينزل، محصورة ±0.3.
  static double beamAngle(BalanceEquation e, int x) {
    final l = lhs(e, x), r = rhs(e, x);
    final scale = math.max(1, math.max(l.abs(), r.abs()));
    return ((l - r) / scale).clamp(-1.0, 1.0) * 0.3;
  }
}

class BalanceScaleInteractive extends StatefulWidget {
  const BalanceScaleInteractive({super.key, required this.lessonId, this.textScale = 1});

  final String lessonId;
  final double textScale;

  @override
  State<BalanceScaleInteractive> createState() => _BalanceScaleState();
}

class _BalanceScaleState extends State<BalanceScaleInteractive> {
  int _preset = 0;
  int _x = 0;

  List<BalanceEquation> get _eqs => BalanceMath.forLesson(widget.lessonId);

  @override
  Widget build(BuildContext context) {
    final e = _eqs[_preset];
    final x = _x.clamp(0, e.max);
    return InteractiveShell(
      instruction: 'جرّب قيمة ${e.v} لين يتعادل الميزان.',
      canvas: _ScaleCanvas(eq: e, x: x),
      controls: [
        LabeledSlider(
          label: 'قيمة ${e.v}',
          value: x.toDouble(),
          min: 0,
          max: e.max.toDouble(),
          divisions: e.max,
          onChanged: (v) => setState(() => _x = v.round()),
        ),
        Row(children: [
          Expanded(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(e.text, key: const ValueKey('ix-equation'), style: context.type.title.copyWith(color: Theme.of(context).colorScheme.onSurface)),
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => setState(() {
              _preset = (_preset + 1) % _eqs.length;
              _x = 0;
            }),
            icon: const Icon(Icons.refresh),
            label: const Text('مثال ثاني'),
          ),
        ]),
      ],
      big: BalanceMath.relation(e, x),
      sentence: BalanceMath.sentence(e, x),
      textScale: widget.textScale,
    );
  }
}

class _ScaleCanvas extends StatelessWidget {
  const _ScaleCanvas({required this.eq, required this.x});

  final BalanceEquation eq;
  final int x;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'ميزان: ${BalanceMath.relation(eq, x)}',
        child: InteractiveFrame(
          height: 220,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: BalanceMath.beamAngle(eq, x)),
            // مع «تقليل الحركة» الكفّة تنتقل لمكانها مباشرة بدل الميلان.
            duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.standard,
            builder: (context, angle, _) => CustomPaint(
              size: Size.infinite,
              painter: _ScalePainter(
                angle: angle,
                left: '${BalanceMath.lhs(eq, x)}',
                right: '${BalanceMath.rhs(eq, x)}',
                balanced: BalanceMath.heavier(eq, x) == 0,
                palette: context.colors.interactive,
                textStyle: context.type.title,
              ),
            ),
          ),
        ),
      );
}

class _ScalePainter extends CustomPainter {
  _ScalePainter({
    required this.angle,
    required this.left,
    required this.right,
    required this.balanced,
    required this.palette,
    required this.textStyle,
  });

  final double angle;
  final String left, right;
  final bool balanced;
  final TokenInteractivePalette palette;
  final TextStyle textStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final pivot = Offset(cx, 52);
    final half = math.min(size.width / 2 - 56, 120.0);
    final stroke = Paint()
      ..color = palette.axis
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    // العمود والقاعدة.
    canvas.drawLine(pivot, Offset(cx, size.height - 22), stroke);
    canvas.drawLine(Offset(cx - 44, size.height - 20), Offset(cx + 44, size.height - 20), stroke..strokeWidth = 7);
    // العارضة (الزاوية الموجبة = اليسار ينزل).
    final dx = half * math.cos(angle), dy = half * math.sin(angle);
    final l = pivot + Offset(-dx, dy), r = pivot + Offset(dx, -dy);
    canvas.drawLine(l, r, stroke..strokeWidth = 6);
    canvas.drawCircle(pivot, 8, Paint()..color = balanced ? palette.highlight : palette.handle);
    // الكفّتين.
    for (final (end, text, color) in [(l, left, palette.handle), (r, right, palette.highlight)]) {
      final pan = end + const Offset(0, 62);
      final hang = Paint()
        ..color = palette.axis
        ..strokeWidth = 2;
      canvas.drawLine(end, pan + const Offset(-34, 0), hang);
      canvas.drawLine(end, pan + const Offset(34, 0), hang);
      final plate = RRect.fromRectAndRadius(Rect.fromCenter(center: pan + const Offset(0, 8), width: 78, height: 16), const Radius.circular(8));
      canvas.drawRRect(plate, Paint()..color = palette.axis);
      final box = RRect.fromRectAndRadius(Rect.fromCenter(center: pan + const Offset(0, -18), width: 64, height: 38), const Radius.circular(10));
      canvas.drawRRect(box, Paint()..color = color);
      paintCenteredText(canvas, text, pan + const Offset(0, -18), textStyle.copyWith(color: palette.canvas, fontSize: 20, fontWeight: FontWeight.w700), maxWidth: 60);
    }
  }

  @override
  bool shouldRepaint(_ScalePainter old) => true;
}
