// رسم «الأشكال والمساحة» التفاعلي (shape_area). الدروس: u1l6 (الجذر التربيعي)،
// u3l3 (خاصية التوزيع)، u4l4 (المحيط والمساحة)، u4l5 (الدائرة)، u4l8 (الحجم).
// الحساب دوال نقية في [ShapeMath]، والرسم CustomPainter.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import 'interactive_common.dart';

enum ShapeMode {
  sqrt,
  distribute,
  perimeterArea,
  circle,
  volume;

  static ShapeMode forLesson(String lessonId) => switch (lessonId) {
        'u3l3' => distribute,
        'u4l5' => circle,
        'u4l8' => volume,
        'u4l4' => perimeterArea,
        _ => sqrt,
      };
}

abstract final class ShapeMath {
  /// قيمة π المستعملة في المحتوى.
  static const pi = 3.14;

  // الجذر التربيعي.
  static int squareArea(int s) => s * s;
  static String sqrtEquation(int s) => '√${squareArea(s)} = $s';
  static String sqrtSentence(int s) =>
      'مربع ضلعه $s ومساحته $s × $s = ${squareArea(s)}، فالجذر التربيعي للمساحة يرجّع الضلع.';

  // خاصية التوزيع: a(b + c) = ab + ac.
  static int distributeTotal(int a, int b, int c) => a * (b + c);
  static String distributeEquation(int a, int b, int c) =>
      '$a($b + $c) = ${a * b} + ${a * c} = ${distributeTotal(a, b, c)}';
  static String distributeSentence(int a, int b, int c) =>
      'وزّعنا $a على كل حد: $a × $b و$a × $c. المستطيل الكبير يساوي مجموع المستطيلين الصغيرين.';

  // المحيط والمساحة.
  static int perimeter(int l, int w) => 2 * (l + w);
  static int area(int l, int w) => l * w;
  static String perimeterAreaEquation(int l, int w) => '2($l + $w) = ${perimeter(l, w)}  |  $l × $w = ${area(l, w)}';
  static String perimeterAreaSentence(int l, int w) =>
      'المحيط (${perimeter(l, w)}) طول السياج حوالين الشكل، والمساحة (${area(l, w)}) المربعات اللي يغطيها العشب.';

  // الدائرة.
  static double circumference(num r) => 2 * pi * r;
  static double circleArea(num r) => pi * r * r;
  static String circleEquation(num r) => 'C = 2 × $pi × ${fmtNum(r)} = ${fmtNum(circumference(r), decimals: 1)}';
  static String circleSentence(num r) =>
      'المحيط C = 2πr. أما المساحة فهي π × ${fmtNum(r)}² = ${fmtNum(circleArea(r), decimals: 1)}.';

  // الحجم.
  static double volume(double l, double w, double h) => l * w * h;
  static String volumeEquation(double l, double w, double h) =>
      '${fmtNum(l)} × ${fmtNum(w)} × ${fmtNum(h)} = ${fmtNum(volume(l, w, h))}';

  /// اللتر = 1000 سم³، والمتر المكعب = 1000 لتر.
  static String volumeSentence(double l, double w, double h) {
    final v = volume(l, w, h);
    return 'الحجم ${fmtNum(v)} م³، وكل 1 م³ = 1000 لتر، فيعبي ${fmtNum(v * 1000, decimals: 0)} لتر.';
  }
}

class ShapeAreaInteractive extends StatefulWidget {
  const ShapeAreaInteractive({super.key, required this.lessonId, this.textScale = 1});

  final String lessonId;
  final double textScale;

  @override
  State<ShapeAreaInteractive> createState() => _ShapeAreaState();
}

class _ShapeAreaState extends State<ShapeAreaInteractive> {
  late final ShapeMode mode = ShapeMode.forLesson(widget.lessonId);
  int a = 4, b = 4, c = 2;
  double fl = 2, fw = 1, fh = 0.5;

  @override
  void initState() {
    super.initState();
    switch (mode) {
      case ShapeMode.sqrt:
        a = 4;
      case ShapeMode.distribute:
        a = 3;
        b = 4;
        c = 2;
      case ShapeMode.perimeterArea:
        a = 12;
        b = 8;
      case ShapeMode.circle:
        a = 35;
      case ShapeMode.volume:
        break;
    }
  }

  Widget _int(String label, int v, int min, int max, void Function(int) set) => LabeledSlider(
        label: label,
        value: v.toDouble(),
        min: min.toDouble(),
        max: max.toDouble(),
        divisions: max - min,
        onChanged: (x) => setState(() => set(x.round())),
      );

  Widget _half(String label, double v, void Function(double) set) => LabeledSlider(
        label: label,
        value: v,
        min: 0.5,
        max: 6,
        divisions: 11,
        onChanged: (x) => setState(() => set(x)),
      );

  @override
  Widget build(BuildContext context) {
    final p = context.colors.interactive;
    final (instruction, big, sentence, controls, painter) = switch (mode) {
      ShapeMode.sqrt => (
          'غيّر ضلع المربع وشوف مساحته وجذرها.',
          ShapeMath.sqrtEquation(a),
          ShapeMath.sqrtSentence(a),
          [_int('الضلع', a, 1, 12, (v) => a = v)],
          _ShapePainter.grid(cols: a.toDouble(), rows: a.toDouble(), palette: p, textStyle: context.type.label, label: '$a'),
        ),
      ShapeMode.distribute => (
          'غيّر الأرقام وشوف المستطيل الكبير ينقسم لمستطيلين.',
          ShapeMath.distributeEquation(a, b, c),
          ShapeMath.distributeSentence(a, b, c),
          [
            _int('العدد خارج القوس', a, 1, 9, (v) => a = v),
            _int('الحد الأول', b, 1, 9, (v) => b = v),
            _int('الحد الثاني', c, 1, 9, (v) => c = v),
          ],
          _ShapePainter.grid(cols: (b + c).toDouble(), rows: a.toDouble(), split: b.toDouble(), palette: p, textStyle: context.type.label, label: '$b + $c'),
        ),
      ShapeMode.perimeterArea => (
          'غيّر الطول والعرض وشوف السياج والعشب.',
          ShapeMath.perimeterAreaEquation(a, b),
          ShapeMath.perimeterAreaSentence(a, b),
          [_int('الطول', a, 1, 15, (v) => a = v), _int('العرض', b, 1, 15, (v) => b = v)],
          _ShapePainter.grid(cols: a.toDouble(), rows: b.toDouble(), palette: p, textStyle: context.type.label, label: '$a', sideLabel: '$b'),
        ),
      ShapeMode.circle => (
          'غيّر نصف القطر وشوف المحيط والمساحة.',
          ShapeMath.circleEquation(a),
          ShapeMath.circleSentence(a),
          [_int('نصف القطر', a, 1, 40, (v) => a = v)],
          _ShapePainter.circle(radiusFraction: a / 40, palette: p, textStyle: context.type.label, label: 'r = $a'),
        ),
      ShapeMode.volume => (
          'غيّر أبعاد الحوض وشوف حجمه.',
          ShapeMath.volumeEquation(fl, fw, fh),
          ShapeMath.volumeSentence(fl, fw, fh),
          [_half('الطول', fl, (v) => fl = v), _half('العرض', fw, (v) => fw = v), _half('الارتفاع', fh, (v) => fh = v)],
          _ShapePainter.box(l: fl, w: fw, h: fh, palette: p, textStyle: context.type.label),
        ),
    };
    return InteractiveShell(
      instruction: instruction,
      canvas: Semantics(label: 'رسم $big', child: InteractiveFrame(height: 220, child: CustomPaint(size: Size.infinite, painter: painter))),
      controls: controls,
      big: big,
      sentence: sentence,
      textScale: widget.textScale,
    );
  }
}

enum _Kind { grid, circle, box }

class _ShapePainter extends CustomPainter {
  _ShapePainter._(this.kind, this.palette, this.textStyle,
      {this.cols = 0, this.rows = 0, this.split, this.label = '', this.sideLabel, this.radiusFraction = 0, this.l = 0, this.w = 0, this.h = 0});

  factory _ShapePainter.grid({
    required double cols,
    required double rows,
    double? split,
    required TokenInteractivePalette palette,
    required TextStyle textStyle,
    String label = '',
    String? sideLabel,
  }) =>
      _ShapePainter._(_Kind.grid, palette, textStyle, cols: cols, rows: rows, split: split, label: label, sideLabel: sideLabel);

  factory _ShapePainter.circle({
    required double radiusFraction,
    required TokenInteractivePalette palette,
    required TextStyle textStyle,
    required String label,
  }) =>
      _ShapePainter._(_Kind.circle, palette, textStyle, radiusFraction: radiusFraction, label: label);

  factory _ShapePainter.box({
    required double l,
    required double w,
    required double h,
    required TokenInteractivePalette palette,
    required TextStyle textStyle,
  }) =>
      _ShapePainter._(_Kind.box, palette, textStyle, l: l, w: w, h: h);

  final _Kind kind;
  final TokenInteractivePalette palette;
  final TextStyle textStyle;
  final double cols, rows, radiusFraction, l, w, h;
  final double? split;
  final String label;
  final String? sideLabel;

  Paint get _line => Paint()
    ..color = palette.shapeStroke
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2;

  @override
  void paint(Canvas canvas, Size size) {
    switch (kind) {
      case _Kind.grid:
        _paintGrid(canvas, size);
      case _Kind.circle:
        _paintCircle(canvas, size);
      case _Kind.box:
        _paintBox(canvas, size);
    }
  }

  void _paintGrid(Canvas canvas, Size size) {
    final cell = math.min((size.width - 70) / cols, (size.height - 56) / rows);
    final gw = cell * cols, gh = cell * rows;
    final origin = Offset((size.width - gw) / 2, (size.height - gh) / 2);
    final r = origin & Size(gw, gh);
    canvas.drawRect(r, Paint()..color = palette.shapeFill);
    if (split != null) {
      canvas.drawRect(Rect.fromLTWH(origin.dx + split! * cell, origin.dy, gw - split! * cell, gh), Paint()..color = palette.secondaryFill.withValues(alpha: 0.5));
      canvas.drawRect(Rect.fromLTWH(origin.dx, origin.dy, split! * cell, gh), Paint()..color = palette.handleRing);
    }
    final grid = _line..color = palette.shapeStroke.withValues(alpha: 0.45);
    for (var i = 1; i < cols; i++) {
      canvas.drawLine(Offset(origin.dx + i * cell, origin.dy), Offset(origin.dx + i * cell, origin.dy + gh), grid);
    }
    for (var j = 1; j < rows; j++) {
      canvas.drawLine(Offset(origin.dx, origin.dy + j * cell), Offset(origin.dx + gw, origin.dy + j * cell), grid);
    }
    canvas.drawRect(
        r,
        Paint()
          ..color = palette.axis
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
    if (split != null) {
      final x = origin.dx + split! * cell;
      canvas.drawLine(Offset(x, origin.dy), Offset(x, origin.dy + gh), Paint()..color = palette.highlight..strokeWidth = 3.5);
    }
    final s = canvasLabelStyle(textStyle, palette, size: 14);
    paintCenteredText(canvas, label, Offset(origin.dx + gw / 2, origin.dy - 14), s);
    paintCenteredText(canvas, sideLabel ?? fmtNum(rows), Offset(origin.dx - 18, origin.dy + gh / 2), s);
  }

  void _paintCircle(Canvas canvas, Size size) {
    final maxR = math.min(size.width, size.height) / 2 - 20;
    final r = math.max(10.0, maxR * radiusFraction);
    final c = size.center(Offset.zero);
    canvas.drawCircle(c, r, Paint()..color = palette.shapeFill);
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = palette.shapeStroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5);
    canvas.drawLine(c, c + Offset(r, 0), Paint()..color = palette.highlight..strokeWidth = 4..strokeCap = StrokeCap.round);
    canvas.drawCircle(c, 5, Paint()..color = palette.axis);
    paintCenteredText(canvas, label, c + Offset(r / 2, -14), canvasLabelStyle(textStyle, palette, size: 14));
  }

  void _paintBox(Canvas canvas, Size size) {
    final s = math.min((size.width - 40) / (l + 0.5 * w), (size.height - 40) / (h + 0.5 * w));
    final lw = l * s, hh = h * s, od = 0.5 * w * s;
    final x0 = (size.width - (lw + od)) / 2, y0 = (size.height - (hh + od)) / 2 + od;
    final front = Rect.fromLTWH(x0, y0, lw, hh);
    final top = Path()
      ..moveTo(x0, y0)
      ..lineTo(x0 + lw, y0)
      ..lineTo(x0 + lw + od, y0 - od)
      ..lineTo(x0 + od, y0 - od)
      ..close();
    final side = Path()
      ..moveTo(x0 + lw, y0)
      ..lineTo(x0 + lw + od, y0 - od)
      ..lineTo(x0 + lw + od, y0 + hh - od)
      ..lineTo(x0 + lw, y0 + hh)
      ..close();
    canvas.drawRect(front, Paint()..color = palette.shapeFill);
    canvas.drawPath(top, Paint()..color = palette.handleRing);
    canvas.drawPath(side, Paint()..color = palette.secondaryFill);
    final grid = _line..color = palette.shapeStroke.withValues(alpha: 0.4);
    for (var i = 1; i < l; i++) {
      canvas.drawLine(Offset(x0 + i * s, y0), Offset(x0 + i * s, y0 + hh), grid);
    }
    for (var j = 1; j < h; j++) {
      canvas.drawLine(Offset(x0, y0 + j * s), Offset(x0 + lw, y0 + j * s), grid);
    }
    final edge = Paint()
      ..color = palette.axis
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRect(front, edge);
    canvas.drawPath(top, edge);
    canvas.drawPath(side, edge);
    final t = canvasLabelStyle(textStyle, palette, size: 13);
    paintCenteredText(canvas, fmtNum(l), Offset(x0 + lw / 2, y0 + hh + 14), t);
    paintCenteredText(canvas, fmtNum(h), Offset(x0 - 14, y0 + hh / 2), t);
    paintCenteredText(canvas, fmtNum(w), Offset(x0 + lw + od + 12, y0 - od / 2), t);
  }

  @override
  bool shouldRepaint(_ShapePainter old) => true;
}
