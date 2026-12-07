// رسم «المثلث القائم» التفاعلي (right_triangle) لدرس u4l6 (نظرية فيثاغورس):
// مربع على كل ضلع، ومساحتا الصغيرين تساويان مساحة الكبير.
// الحساب دوال نقية في [PythagorasMath].
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import 'interactive_common.dart';

abstract final class PythagorasMath {
  static int sumOfSquares(int a, int b) => a * a + b * b;
  static double hypotenuse(int a, int b) => math.sqrt(sumOfSquares(a, b));

  static bool isPerfectSquare(int n) {
    final r = math.sqrt(n).round();
    return r * r == n;
  }

  /// ثلاثية فيثاغورسية (كلها أعداد صحيحة).
  static bool isTriple(int a, int b) => isPerfectSquare(sumOfSquares(a, b));

  /// الضلع الناقص لما نعرف الوتر [c] وضلع [a] (يلزم c > a).
  static double leg(int c, int a) => math.sqrt((c * c - a * a).toDouble());

  /// جذر عدد كنص: صحيح لو مربع كامل وإلا تقريب بخانتين.
  static String rootText(int n) => isPerfectSquare(n) ? '${math.sqrt(n).round()}' : '≈ ${fmtNum(math.sqrt(n))}';

  static String hypotenuseEquation(int a, int b) => '$a² + $b² = ${a * a} + ${b * b} = ${sumOfSquares(a, b)}';

  static String hypotenuseSentence(int a, int b) {
    final n = sumOfSquares(a, b);
    final r = isPerfectSquare(n) ? '${math.sqrt(n).round()}' : '≈ ${fmtNum(math.sqrt(n))}';
    return 'الوتر c = √$n ${isPerfectSquare(n) ? '=' : ''} $r.${isTriple(a, b) ? ' ثلاثية فيثاغورسية: كلها أعداد صحيحة!' : ''}';
  }

  static String legEquation(int c, int a) => '$c² - $a² = ${c * c} - ${a * a} = ${c * c - a * a}';

  static String legSentence(int c, int a) {
    final n = c * c - a * a;
    return 'الضلع الناقص = √$n ${isPerfectSquare(n) ? '=' : ''} ${rootText(n)}.';
  }
}

class RightTriangleInteractive extends StatefulWidget {
  const RightTriangleInteractive({super.key, this.lessonId = 'u4l6', this.textScale = 1});

  final String lessonId;
  final double textScale;

  @override
  State<RightTriangleInteractive> createState() => _RightTriangleState();
}

class _RightTriangleState extends State<RightTriangleInteractive> {
  bool _findHyp = true;
  int a = 3, b = 4; // أضلاع
  int c = 5, la = 3; // وضع الضلع الناقص

  @override
  Widget build(BuildContext context) {
    final legMode = !_findHyp;
    final sa = legMode ? la.toDouble() : a.toDouble();
    final sb = legMode ? PythagorasMath.leg(c, la) : b.toDouble();
    final labels = legMode ? ('$la', 'ب', '$c') : ('$a', '$b', 'c');
    return InteractiveShell(
      instruction: legMode ? 'اعرف الوتر وضلع، وشوف الضلع الناقص.' : 'غيّر الضلعين وشوف مربع الوتر.',
      canvas: Semantics(
        label: 'مثلث قائم أضلاعه ${labels.$1} و${labels.$2} والوتر ${labels.$3}',
        child: InteractiveFrame(
          height: 230,
          child: CustomPaint(
            size: Size.infinite,
            painter: _PythagorasPainter(a: sa, b: sb, labels: labels, legMode: legMode, palette: context.colors.interactive, textStyle: context.type.label),
          ),
        ),
      ),
      controls: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [ButtonSegment(value: true, label: Text('أوجد الوتر')), ButtonSegment(value: false, label: Text('أوجد ضلع'))],
            selected: {_findHyp},
            onSelectionChanged: (v) => setState(() => _findHyp = v.first),
          ),
        ),
        if (!legMode) ...[
          StepperRow(label: 'الضلع الأفقي', value: b, min: 1, max: 12, onChanged: (v) => setState(() => b = v)),
          StepperRow(label: 'الضلع العمودي', value: a, min: 1, max: 12, onChanged: (v) => setState(() => a = v)),
        ] else ...[
          StepperRow(label: 'الوتر', value: c, min: 2, max: 13, onChanged: (v) => setState(() {
                c = v;
                la = la.clamp(1, v - 1);
              })),
          StepperRow(label: 'الضلع المعروف', value: la, min: 1, max: c - 1, onChanged: (v) => setState(() => la = v)),
        ],
      ],
      big: legMode ? PythagorasMath.legEquation(c, la) : PythagorasMath.hypotenuseEquation(a, b),
      sentence: legMode ? PythagorasMath.legSentence(c, la) : PythagorasMath.hypotenuseSentence(a, b),
      textScale: widget.textScale,
    );
  }
}

class _PythagorasPainter extends CustomPainter {
  _PythagorasPainter({required this.a, required this.b, required this.labels, required this.legMode, required this.palette, required this.textStyle});

  /// a ضلع عمودي، b ضلع أفقي (وحدات).
  final double a, b;
  final (String, String, String) labels;
  final bool legMode;
  final TokenInteractivePalette palette;
  final TextStyle textStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final wUnits = 2 * a + b, hUnits = a + 2 * b;
    final s = math.min((size.width - 24) / wUnits, (size.height - 24) / hUnits);
    final ox = (size.width - wUnits * s) / 2 + a * s;
    final oy = (size.height - hUnits * s) / 2 + (a + b) * s; // y الأصل (يمتد للأعلى a+b)
    Offset p(double x, double y) => Offset(ox + x * s, oy - y * s);
    Path poly(List<Offset> pts) => Path()..addPolygon(pts, true);
    final edge = Paint()
      ..color = palette.axis
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;

    final sqA = poly([p(0, 0), p(0, a), p(-a, a), p(-a, 0)]);
    final sqB = poly([p(0, 0), p(b, 0), p(b, -b), p(0, -b)]);
    final sqC = poly([p(b, 0), p(0, a), p(a, a + b), p(a + b, b)]);
    final tri = poly([p(0, 0), p(b, 0), p(0, a)]);
    canvas.drawPath(sqA, Paint()..color = palette.handle.withValues(alpha: 0.35));
    canvas.drawPath(sqB, Paint()..color = palette.highlight.withValues(alpha: 0.45));
    canvas.drawPath(sqC, Paint()..color = palette.secondaryFill.withValues(alpha: 0.6));
    for (final q in [sqA, sqB, sqC]) {
      canvas.drawPath(q, edge);
    }
    canvas.drawPath(tri, Paint()..color = palette.shapeFill);
    canvas.drawPath(
        tri,
        Paint()
          ..color = palette.shapeStroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..strokeJoin = StrokeJoin.round);
    // علامة الزاوية القائمة.
    final k = math.min(a, b) * 0.22;
    canvas.drawPath(
        Path()
          ..moveTo(p(k, 0).dx, p(k, 0).dy)
          ..lineTo(p(k, k).dx, p(k, k).dy)
          ..lineTo(p(0, k).dx, p(0, k).dy),
        edge);
    final t = canvasLabelStyle(textStyle, palette, size: 13);
    // مساحات المربعات (اسم الضلع في المربع المقابل).
    String sq(double v, String name) => '$name² = ${fmtNum(v * v, decimals: 1)}';
    paintCenteredText(canvas, sq(a, legMode ? labels.$1 : 'a'), p(-a / 2, a / 2), t, maxWidth: a * s);
    paintCenteredText(canvas, sq(b, legMode ? labels.$2 : 'b'), p(b / 2, -b / 2), t, maxWidth: b * s);
    paintCenteredText(canvas, '${labels.$3}² = ${fmtNum(a * a + b * b, decimals: 1)}', p((a + b) / 2, (a + b) / 2), t, maxWidth: math.sqrt(a * a + b * b) * s);
  }

  @override
  bool shouldRepaint(_PythagorasPainter old) => true;
}
