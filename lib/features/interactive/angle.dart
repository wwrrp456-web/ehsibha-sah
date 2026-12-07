// رسم «الزوايا» التفاعلي (angle). الدروس: u4l1 (زاويتان على مستقيم)،
// u4l2 (مجموع زوايا المثلث)، u4l3 (زوايا المضلعات). الحساب دوال نقية في [AngleMath].
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import 'interactive_common.dart';

enum AngleMode {
  straight,
  triangle,
  polygon;

  static AngleMode forLesson(String lessonId) => switch (lessonId) {
        'u4l2' => triangle,
        'u4l3' => polygon,
        _ => straight,
      };
}

abstract final class AngleMath {
  static String classify(int deg) {
    if (deg == 90) return 'قائمة';
    if (deg == 180) return 'مستقيمة';
    return deg < 90 ? 'حادة' : 'منفرجة';
  }

  // زاويتان على خط مستقيم.
  static int supplement(int a) => 180 - a;
  static String straightEquation(int a) => '$a° + ${supplement(a)}° = 180°';
  static String straightSentence(int a) {
    final comp = a < 90 ? ' والمتتامة (مع 90°) ${90 - a}°.' : '.';
    return 'زاوية ${classify(a)}. الزاويتان على خط مستقيم مجموعهما 180°، فالثانية ${supplement(a)}°$comp';
  }

  // المثلث.
  static int third(int a, int b) => 180 - a - b;
  static String triangleEquation(int a, int b) => '$a° + $b° + ${third(a, b)}° = 180°';
  static String triangleKind(int a, int b) {
    final angles = [a, b, third(a, b)];
    final byAngle = angles.any((x) => x == 90) ? 'قائم الزاوية' : (angles.any((x) => x > 90) ? 'منفرج الزاوية' : 'حاد الزوايا');
    final equal = {a, b, third(a, b)}.length;
    final bySide = equal == 1 ? 'متساوي الأضلاع' : (equal == 2 ? 'متساوي الساقين' : 'مختلف الأضلاع');
    return '$byAngle و$bySide';
  }

  static String triangleSentence(int a, int b) =>
      'الزاوية الثالثة ${third(a, b)}° لأن المجموع دايم 180°. المثلث: ${triangleKind(a, b)}.';

  /// أقصى قيمة للزاوية الثانية بحيث تبقى الثالثة 10° على الأقل.
  static int maxSecond(int a) => math.max(10, 170 - a);

  // المضلع المنتظم.
  static const names = {
    3: 'المثلث',
    4: 'الرباعي',
    5: 'الخماسي',
    6: 'السداسي',
    7: 'السباعي',
    8: 'الثماني',
    9: 'التساعي',
    10: 'العشاري',
    11: 'ذو الـ11 ضلع',
    12: 'ذو الـ12 ضلع',
  };

  static int angleSum(int n) => (n - 2) * 180;
  static double interior(int n) => angleSum(n) / n;
  static int triangleCount(int n) => n - 2;
  static String polygonEquation(int n) => '($n - 2) × 180° = ${angleSum(n)}°';
  static String polygonSentence(int n) =>
      'نقسم ${names[n]} لـ ${triangleCount(n)} مثلثات من رأس واحد. كل زاوية في المنتظم = ${angleSum(n)} ÷ $n = ${fmtNum(interior(n), decimals: 1)}°.';
}

class AngleInteractive extends StatefulWidget {
  const AngleInteractive({super.key, required this.lessonId, this.textScale = 1});

  final String lessonId;
  final double textScale;

  @override
  State<AngleInteractive> createState() => _AngleState();
}

class _AngleState extends State<AngleInteractive> {
  late final AngleMode mode = AngleMode.forLesson(widget.lessonId);
  late int a = switch (mode) { AngleMode.straight => 125, AngleMode.triangle => 50, AngleMode.polygon => 6 };
  int b = 70;

  @override
  Widget build(BuildContext context) {
    final p = context.colors.interactive;
    final ts = context.type.label;
    switch (mode) {
      case AngleMode.straight:
        return InteractiveShell(
          instruction: 'حرّك الشريط وشوف الزاويتين على الخط المستقيم.',
          canvas: _canvas(_AnglePainter(mode, a.toDouble(), 0, p, ts), 'زاوية $a درجة'),
          controls: [
            LabeledSlider(label: 'الزاوية', value: a.toDouble(), min: 0, max: 180, divisions: 36, display: '$a°', onChanged: (v) => setState(() => a = (v / 5).round() * 5)),
          ],
          big: AngleMath.straightEquation(a),
          sentence: AngleMath.straightSentence(a),
          textScale: widget.textScale,
        );
      case AngleMode.triangle:
        final bb = b.clamp(10, AngleMath.maxSecond(a));
        return InteractiveShell(
          instruction: 'غيّر زاويتين وشوف الثالثة تتغيّر لحالها.',
          canvas: _canvas(_AnglePainter(mode, a.toDouble(), bb.toDouble(), p, ts), 'مثلث زواياه $a و$bb و${AngleMath.third(a, bb)} درجة'),
          controls: [
            LabeledSlider(label: 'الزاوية الأولى', value: a.toDouble(), min: 10, max: 160, divisions: 30, display: '$a°', onChanged: (v) => setState(() => a = (v / 5).round() * 5)),
            LabeledSlider(
                label: 'الثانية',
                value: bb.toDouble(),
                min: 10,
                max: AngleMath.maxSecond(a).toDouble().clamp(11, 160),
                divisions: ((AngleMath.maxSecond(a) - 10) / 5).round().clamp(1, 40),
                display: '$bb°',
                onChanged: (v) => setState(() => b = (v / 5).round() * 5)),
          ],
          big: AngleMath.triangleEquation(a, bb),
          sentence: AngleMath.triangleSentence(a, bb),
          textScale: widget.textScale,
        );
      case AngleMode.polygon:
        return InteractiveShell(
          instruction: 'غيّر عدد الأضلاع وشوف المثلثات داخل المضلع.',
          canvas: _canvas(_AnglePainter(mode, a.toDouble(), 0, p, ts), 'مضلع منتظم $a أضلاع'),
          controls: [StepperRow(label: 'عدد الأضلاع', value: a, min: 3, max: 12, onChanged: (v) => setState(() => a = v))],
          big: AngleMath.polygonEquation(a),
          sentence: AngleMath.polygonSentence(a),
          textScale: widget.textScale,
        );
    }
  }

  Widget _canvas(CustomPainter painter, String label) =>
      Semantics(label: label, child: InteractiveFrame(height: 210, child: CustomPaint(size: Size.infinite, painter: painter)));
}

class _AnglePainter extends CustomPainter {
  _AnglePainter(this.mode, this.a, this.b, this.palette, this.textStyle);

  final AngleMode mode;
  final double a, b;
  final TokenInteractivePalette palette;
  final TextStyle textStyle;

  Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  /// قوس زاوية عند [v] من اتجاه [from] بمقدار [sweep] (راديان، موجب = عكس عقارب الساعة على الشاشة).
  void _arc(Canvas canvas, Offset v, double radius, double from, double sweep, Color color, String text) {
    final rect = Rect.fromCircle(center: v, radius: radius);
    canvas.drawArc(rect, -from, -sweep, true, Paint()..color = color.withValues(alpha: 0.35));
    canvas.drawArc(rect, -from, -sweep, false, _stroke(color, 3));
    final mid = from + sweep / 2;
    paintCenteredText(canvas, text, v + Offset(math.cos(mid), -math.sin(mid)) * (radius + 16), canvasLabelStyle(textStyle, palette, size: 13));
  }

  double _rad(double d) => d * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    switch (mode) {
      case AngleMode.straight:
        final v = Offset(size.width / 2, size.height - 36);
        final len = math.min(size.width / 2 - 20, size.height - 60);
        canvas.drawLine(v - Offset(len, 0), v + Offset(len, 0), _stroke(palette.axis, 3));
        final th = _rad(a);
        canvas.drawLine(v, v + Offset(math.cos(th), -math.sin(th)) * len, _stroke(palette.shapeStroke, 4));
        _arc(canvas, v, 40, 0, th, palette.handle, '${a.round()}°');
        _arc(canvas, v, 40, th, math.pi - th, palette.highlight, '${(180 - a).round()}°');
        canvas.drawCircle(v, 6, Paint()..color = palette.axis);
      case AngleMode.triangle:
        final c = 180 - a - b;
        final sa = _rad(a), sb = _rad(b), sc = _rad(c);
        final acLen = math.sin(sb) / math.sin(sc);
        final apex = Offset(acLen * math.cos(sa), acLen * math.sin(sa)); // y لفوق
        final minX = math.min(0.0, apex.dx), maxX = math.max(1.0, apex.dx);
        final s = math.min((size.width - 90) / (maxX - minX), (size.height - 70) / apex.dy);
        final ox = (size.width - (maxX - minX) * s) / 2 - minX * s, oy = size.height - 32;
        Offset pt(Offset u) => Offset(ox + u.dx * s, oy - u.dy * s);
        final pa = pt(Offset.zero), pb = pt(const Offset(1, 0)), pc = pt(apex);
        final tri = Path()
          ..moveTo(pa.dx, pa.dy)
          ..lineTo(pb.dx, pb.dy)
          ..lineTo(pc.dx, pc.dy)
          ..close();
        canvas.drawPath(tri, Paint()..color = palette.shapeFill);
        canvas.drawPath(tri, _stroke(palette.shapeStroke, 3.5));
        _arc(canvas, pa, 26, 0, sa, palette.handle, '${a.round()}°');
        _arc(canvas, pb, 26, math.pi - sb, sb, palette.secondaryStroke, '${b.round()}°');
        final toA = math.atan2(pa.dy - pc.dy, pa.dx - pc.dx), toB = math.atan2(pb.dy - pc.dy, pb.dx - pc.dx);
        // زاوية الرأس: من اتجاه A إلى اتجاه B (على الشاشة y لتحت، فنعكس الإشارة).
        _arc(canvas, pc, 24, -toA, toA - toB, palette.highlight, '${c.round()}°');
      case AngleMode.polygon:
        final n = a.round();
        final center = size.center(Offset.zero);
        final r = math.min(size.width, size.height) / 2 - 28;
        final pts = [for (var i = 0; i < n; i++) center + Offset(math.cos(-math.pi / 2 + 2 * math.pi * i / n), math.sin(-math.pi / 2 + 2 * math.pi * i / n)) * r];
        final poly = Path()..addPolygon(pts, true);
        canvas.drawPath(poly, Paint()..color = palette.shapeFill);
        for (var i = 2; i < n - 1; i++) {
          canvas.drawLine(pts[0], pts[i], _stroke(palette.highlight, 2.5));
        }
        canvas.drawPath(poly, _stroke(palette.shapeStroke, 3.5));
        final interior = AngleMath.interior(n);
        paintCenteredText(canvas, '${fmtNum(interior, decimals: 1)}°', center, canvasLabelStyle(textStyle, palette, size: 16));
        final toNext = math.atan2(pts[1].dy - pts[0].dy, pts[1].dx - pts[0].dx);
        final toPrev = math.atan2(pts[n - 1].dy - pts[0].dy, pts[n - 1].dx - pts[0].dx);
        canvas.drawArc(Rect.fromCircle(center: pts[0], radius: 22), toNext, toPrev - toNext < 0 ? toPrev - toNext + 2 * math.pi : toPrev - toNext, true, Paint()..color = palette.handle.withValues(alpha: 0.5));
    }
  }

  @override
  bool shouldRepaint(_AnglePainter old) => true;
}
