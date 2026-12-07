// رسم «خط الأعداد» التفاعلي (number_line) من جدول الرسوم في دليل المحتوى:
// «خط أعداد، يحرّك المتعلّم نقطة ويرى القيمة والمقارنة». الدروس: u1l1، u1l2، u2l5، u3l7.
//
// كل درس له وضع يناسب فكرته، والمنطق الحسابي دوال نقية في [NumberLineMath]
// (مختبرة)، والرسم CustomPainter بألوان color.interactive من الهوية.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/math_text.dart';

/// أوضاع خط الأعداد.
enum NumberLineMode {
  /// u1l1: نقطتين ومقارنة (أيهم أكبر).
  compare,

  /// u1l2: نقطة بداية + جمع/طرح عدد (موجب أو سالب) وقوس الحركة.
  move,

  /// u2l5: عدد عشري بين 0 و3 وكسره من 100.
  decimal,

  /// u3l7: متباينة: إشارة + حد، والحل شعاع ملوّن.
  inequality;

  static NumberLineMode forLesson(String lessonId) => switch (lessonId) {
        'u1l2' => move,
        'u2l5' => decimal,
        'u3l7' => inequality,
        _ => compare,
      };
}

enum IneqOp {
  lt('<'),
  gt('>'),
  le('≤'),
  ge('≥');

  const IneqOp(this.symbol);
  final String symbol;
}

/// الحساب والجمل (نقية، بدون واجهة).
abstract final class NumberLineMath {
  /// عدد بصيغة المحتوى: سالب بشرطة عادية، والعشري بدون أصفار زايدة.
  static String fmt(num v) {
    final r = (v * 100).round() / 100;
    if (r == r.roundToDouble()) return r.round().toString();
    var s = r.toStringAsFixed(2);
    if (s.endsWith('0')) s = s.substring(0, s.length - 1);
    return s;
  }

  /// العدد داخل قوس لو سالب (عشان 5 - (-3) تنقرى صح).
  static String paren(num v) => v < 0 ? '(${fmt(v)})' : fmt(v);

  static String compareSymbol(int a, int b) => a < b ? '<' : (a > b ? '>' : '=');

  /// جملة المقارنة بين نقطتين على الخط.
  static String compareSentence(int a, int b) {
    if (a == b) return '${fmt(a)} = ${fmt(b)}. النقطتين فوق بعض.';
    final small = math.min(a, b), big = math.max(a, b);
    final why = (small < 0 && big < 0)
        ? 'الاثنين سالبين، و${fmt(small)} أبعد عن الصفر يسار، فهو أصغر.'
        : 'اللي على اليسار دايم أصغر.';
    return '${fmt(small)} أصغر من ${fmt(big)}: $why';
  }

  /// نتيجة الجمع أو الطرح.
  static int moveResult(int start, bool add, int amount) => add ? start + amount : start - amount;

  /// الحركة الفعلية على الخط (موجب = يمين).
  static int moveDelta(bool add, int amount) => add ? amount : -amount;

  static String moveEquation(int start, bool add, int amount) =>
      '${fmt(start)} ${add ? '+' : '-'} ${paren(amount)} = ${fmt(moveResult(start, add, amount))}';

  static String moveSentence(bool add, int amount) {
    final d = moveDelta(add, amount);
    if (d == 0) return 'ما تحركنا: جمع أو طرح الصفر ما يغيّر شي.';
    final dir = d > 0 ? 'يمين' : 'يسار';
    final steps = d.abs();
    if (!add && amount < 0) return 'طرح عدد سالب يعكس اتجاهه: نمشي $steps خطوات $dir، مثل لما ينشال عنك دين.';
    if (add && amount < 0) return 'جمع عدد سالب مثل الطرح: نمشي $steps خطوات $dir.';
    return add ? 'الجمع يمشّينا $dir $steps خطوات.' : 'الطرح يمشّينا $dir $steps خطوات.';
  }

  /// العشري ككسر من 100 (0.75 = 75/100).
  static String decimalAsHundredths(double v) {
    final h = (v * 100).round();
    return '${fmt(v)} = $h/100';
  }

  static String decimalSentence(double v) {
    final lo = v.floor(), hi = v.ceil();
    if (lo == hi) return '${fmt(v)} عدد صحيح بالضبط.';
    final tenths = ((v - lo) * 10).floor();
    final hundredths = ((v - lo) * 100).round() % 10;
    final parts = <String>[
      if (tenths > 0) '$tenths أجزاء من عشرة',
      if (hundredths > 0) '$hundredths من مية',
    ];
    final nearest = (v - lo) < 0.5 ? lo : hi;
    return 'بين $lo و$hi${parts.isEmpty ? '' : ' (${parts.join(' و')})'}، وأقرب لـ $nearest.';
  }

  static bool satisfies(num x, IneqOp op, num b) => switch (op) {
        IneqOp.lt => x < b,
        IneqOp.gt => x > b,
        IneqOp.le => x <= b,
        IneqOp.ge => x >= b,
      };

  static bool isClosed(IneqOp op) => op == IneqOp.le || op == IneqOp.ge;
  static bool goesRight(IneqOp op) => op == IneqOp.gt || op == IneqOp.ge;

  /// ثلاث أعداد صحيحة من الحل، أقرب شي للحد.
  static List<int> sampleSolutions(IneqOp op, int b) {
    final start = isClosed(op) ? b : (goesRight(op) ? b + 1 : b - 1);
    final step = goesRight(op) ? 1 : -1;
    return [for (var i = 0; i < 3; i++) start + i * step];
  }

  static String inequalitySentence(IneqOp op, int b) {
    final s = sampleSolutions(op, b).map(fmt).join('، ');
    final circle = isClosed(op) ? 'الدائرة مليانة لأن ${fmt(b)} نفسه من الحل' : 'الدائرة فاضية لأن ${fmt(b)} نفسه مو من الحل';
    return 'أمثلة من الحل: $s ... و$circle.';
  }
}

/// بطاقة «جرّب بنفسك» لخط الأعداد.
class NumberLineInteractive extends StatelessWidget {
  const NumberLineInteractive({super.key, required this.lessonId, this.textScale = 1});

  final String lessonId;
  final double textScale;

  @override
  Widget build(BuildContext context) => switch (NumberLineMode.forLesson(lessonId)) {
        NumberLineMode.compare => _CompareMode(textScale: textScale),
        NumberLineMode.move => _MoveMode(textScale: textScale),
        NumberLineMode.decimal => _DecimalMode(textScale: textScale),
        NumberLineMode.inequality => _InequalityMode(textScale: textScale),
      };
}

// ---------------- الأوضاع ----------------

class _Shell extends StatelessWidget {
  const _Shell({required this.instruction, required this.line, required this.readout, this.controls});

  final String instruction;
  final Widget line;
  final Widget readout;
  final Widget? controls;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 72),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(instruction, style: context.type.body.copyWith(color: context.colors.textSecondary)),
            const SizedBox(height: AppSpacing.sm),
            line,
            if (controls != null) ...[const SizedBox(height: AppSpacing.sm), controls!],
            const SizedBox(height: AppSpacing.md),
            readout,
          ],
        ),
      );
}

class _Readout extends StatelessWidget {
  const _Readout({required this.big, required this.sentence, this.textScale = 1});

  final String big;
  final String sentence;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: AppRadius.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(big,
                key: const ValueKey('nl-readout'),
                textAlign: TextAlign.center,
                style: context.type.headline.copyWith(color: scheme.onPrimaryContainer, fontSize: 30 * textScale)),
          ),
          const SizedBox(height: AppSpacing.xs),
          MathText(sentence,
              style: context.type.body.copyWith(color: scheme.onPrimaryContainer, fontSize: 16 * textScale),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _CompareMode extends StatefulWidget {
  const _CompareMode({required this.textScale});
  final double textScale;
  @override
  State<_CompareMode> createState() => _CompareModeState();
}

class _CompareModeState extends State<_CompareMode> {
  int _a = -7, _b = -3;

  @override
  Widget build(BuildContext context) {
    final ic = context.colors.interactive;
    return _Shell(
      instruction: 'اسحب النقطتين وشوف مين الأكبر.',
      line: NumberLineCanvas(
        min: -10,
        max: 10,
        labelEvery: 2,
        handles: [
          NumberLineHandle(value: _a.toDouble(), color: ic.handle, name: 'أ'),
          NumberLineHandle(value: _b.toDouble(), color: ic.secondaryStroke, name: 'ب'),
        ],
        onChanged: (i, v) => setState(() => i == 0 ? _a = v.round() : _b = v.round()),
      ),
      readout: _Readout(
        big: '${NumberLineMath.fmt(_a)}  ${NumberLineMath.compareSymbol(_a, _b)}  ${NumberLineMath.fmt(_b)}',
        sentence: NumberLineMath.compareSentence(_a, _b),
        textScale: widget.textScale,
      ),
    );
  }
}

class _MoveMode extends StatefulWidget {
  const _MoveMode({required this.textScale});
  final double textScale;
  @override
  State<_MoveMode> createState() => _MoveModeState();
}

class _MoveModeState extends State<_MoveMode> {
  int _start = 5;
  bool _add = false;
  int _amount = -3;

  @override
  Widget build(BuildContext context) {
    final ic = context.colors.interactive;
    final result = NumberLineMath.moveResult(_start, _add, _amount);
    final scheme = Theme.of(context).colorScheme;
    return _Shell(
      instruction: 'اسحب نقطة البداية، واختر العملية والعدد.',
      line: NumberLineCanvas(
        min: -15,
        max: 15,
        labelEvery: 5,
        handles: [
          NumberLineHandle(value: _start.toDouble(), color: ic.handle, name: 'البداية'),
          NumberLineHandle(value: result.toDouble(), color: ic.highlight, name: 'النتيجة', draggable: false),
        ],
        arc: (_start.toDouble(), result.toDouble()),
        onChanged: (i, v) => setState(() => _start = v.round().clamp(-10, 10)),
      ),
      controls: Row(
        children: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: true, label: Text('جمع +')),
              ButtonSegment(value: false, label: Text('طرح -')),
            ],
            selected: {_add},
            onSelectionChanged: (v) => setState(() => _add = v.first),
          ),
          const Spacer(),
          IconButton.filledTonal(
            tooltip: 'أصغر',
            onPressed: _amount > -5 ? () => setState(() => _amount--) : null,
            icon: const Icon(Icons.remove),
          ),
          SizedBox(
            width: 52,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(NumberLineMath.paren(_amount),
                  textAlign: TextAlign.center, style: context.type.title.copyWith(color: scheme.onSurface)),
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'أكبر',
            onPressed: _amount < 5 ? () => setState(() => _amount++) : null,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      readout: _Readout(
        big: NumberLineMath.moveEquation(_start, _add, _amount),
        sentence: NumberLineMath.moveSentence(_add, _amount),
        textScale: widget.textScale,
      ),
    );
  }
}

class _DecimalMode extends StatefulWidget {
  const _DecimalMode({required this.textScale});
  final double textScale;
  @override
  State<_DecimalMode> createState() => _DecimalModeState();
}

class _DecimalModeState extends State<_DecimalMode> {
  double _v = 0.75;

  @override
  Widget build(BuildContext context) {
    final ic = context.colors.interactive;
    return _Shell(
      instruction: 'اسحب النقطة بين 0 و3، وشوف العدد العشري وكسره.',
      line: NumberLineCanvas(
        min: 0,
        max: 3,
        tickEvery: 0.1,
        labelEvery: 0.5,
        snap: 0.05,
        handles: [NumberLineHandle(value: _v, color: ic.handle, name: 'العدد')],
        onChanged: (i, v) => setState(() => _v = v),
      ),
      readout: _Readout(
        big: NumberLineMath.decimalAsHundredths(_v),
        sentence: NumberLineMath.decimalSentence(_v),
        textScale: widget.textScale,
      ),
    );
  }
}

class _InequalityMode extends StatefulWidget {
  const _InequalityMode({required this.textScale});
  final double textScale;
  @override
  State<_InequalityMode> createState() => _InequalityModeState();
}

class _InequalityModeState extends State<_InequalityMode> {
  IneqOp _op = IneqOp.gt;
  int _b = 3;

  @override
  Widget build(BuildContext context) {
    final ic = context.colors.interactive;
    return _Shell(
      instruction: 'اختر الإشارة واسحب الحد، وشوف وين الحلول.',
      line: NumberLineCanvas(
        min: -10,
        max: 10,
        labelEvery: 2,
        handles: [
          NumberLineHandle(
            value: _b.toDouble(),
            color: ic.handle,
            name: 'الحد',
            hollow: !NumberLineMath.isClosed(_op),
          ),
        ],
        ray: (boundary: _b.toDouble(), toRight: NumberLineMath.goesRight(_op)),
        onChanged: (i, v) => setState(() => _b = v.round()),
      ),
      controls: Directionality(
        textDirection: TextDirection.ltr,
        child: SegmentedButton<IneqOp>(
          showSelectedIcon: false,
          segments: [for (final o in IneqOp.values) ButtonSegment(value: o, label: Text('x ${o.symbol}'))],
          selected: {_op},
          onSelectionChanged: (v) => setState(() => _op = v.first),
        ),
      ),
      readout: _Readout(
        big: 'x ${_op.symbol} ${NumberLineMath.fmt(_b)}',
        sentence: NumberLineMath.inequalitySentence(_op, _b),
        textScale: widget.textScale,
      ),
    );
  }
}

// ---------------- الرسم ----------------

@immutable
class NumberLineHandle {
  const NumberLineHandle({
    required this.value,
    required this.color,
    required this.name,
    this.draggable = true,
    this.hollow = false,
  });

  final double value;
  final Color color;
  final String name;
  final bool draggable;

  /// دائرة فاضية (المتباينة بدون «يساوي»).
  final bool hollow;
}

/// خط أعداد قابل للسحب. دايم LTR (السالب يسار).
class NumberLineCanvas extends StatefulWidget {
  const NumberLineCanvas({
    super.key,
    required this.min,
    required this.max,
    required this.handles,
    required this.onChanged,
    this.tickEvery = 1,
    this.labelEvery = 1,
    this.snap = 1,
    this.arc,
    this.ray,
  });

  final double min;
  final double max;
  final double tickEvery;
  final double labelEvery;
  final double snap;
  final List<NumberLineHandle> handles;
  final void Function(int handle, double value) onChanged;

  /// قوس حركة من قيمة لقيمة (الجمع والطرح).
  final (double, double)? arc;

  /// شعاع حل المتباينة.
  final ({double boundary, bool toRight})? ray;

  static const height = 132.0;
  static const pad = 22.0;

  @override
  State<NumberLineCanvas> createState() => _NumberLineCanvasState();
}

class _NumberLineCanvasState extends State<NumberLineCanvas> {
  int? _dragging;

  double _valueAt(double dx, double width) {
    final w = widget;
    final t = ((dx - NumberLineCanvas.pad) / (width - 2 * NumberLineCanvas.pad)).clamp(0.0, 1.0);
    final raw = w.min + t * (w.max - w.min);
    final snapped = (raw / w.snap).round() * w.snap;
    return double.parse(snapped.clamp(w.min, w.max).toStringAsFixed(4));
  }

  int? _nearest(double value) {
    int? best;
    var bestD = double.infinity;
    for (var i = 0; i < widget.handles.length; i++) {
      if (!widget.handles[i].draggable) continue;
      final d = (widget.handles[i].value - value).abs();
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    return best;
  }

  void _moveTo(int? i, double dx, double width) {
    if (i == null) return;
    final v = _valueAt(dx, width);
    if (v != widget.handles[i].value) widget.onChanged(i, v);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final names = widget.handles.map((h) => '${h.name} ${NumberLineMath.fmt(h.value)}').join('، ');
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Semantics(
        label: 'خط أعداد: $names',
        child: LayoutBuilder(builder: (context, c) {
          final width = c.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (d) {
              _dragging = _nearest(_valueAt(d.localPosition.dx, width));
              _moveTo(_dragging, d.localPosition.dx, width);
            },
            onHorizontalDragUpdate: (d) => _moveTo(_dragging, d.localPosition.dx, width),
            onHorizontalDragEnd: (_) => _dragging = null,
            onTapUp: (d) => _moveTo(_nearest(_valueAt(d.localPosition.dx, width)), d.localPosition.dx, width),
            child: Container(
              height: NumberLineCanvas.height,
              decoration: BoxDecoration(
                color: colors.interactive.canvas,
                borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
              ),
              child: CustomPaint(
                size: Size(width, NumberLineCanvas.height),
                painter: _NumberLinePainter(
                  min: widget.min,
                  max: widget.max,
                  tickEvery: widget.tickEvery,
                  labelEvery: widget.labelEvery,
                  handles: widget.handles,
                  arc: widget.arc,
                  ray: widget.ray,
                  palette: colors.interactive,
                  textStyle: context.type.label,
                  surface: Theme.of(context).colorScheme.surface,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _NumberLinePainter extends CustomPainter {
  _NumberLinePainter({
    required this.min,
    required this.max,
    required this.tickEvery,
    required this.labelEvery,
    required this.handles,
    required this.arc,
    required this.ray,
    required this.palette,
    required this.textStyle,
    required this.surface,
  });

  final double min, max, tickEvery, labelEvery;
  final List<NumberLineHandle> handles;
  final (double, double)? arc;
  final ({double boundary, bool toRight})? ray;
  final TokenInteractivePalette palette;
  final TextStyle textStyle;
  final Color surface;

  static const _axisY = 84.0;

  double _x(double v, Size s) => NumberLineCanvas.pad + (v - min) / (max - min) * (s.width - 2 * NumberLineCanvas.pad);

  void _text(Canvas canvas, String t, Offset center, TextStyle style) {
    final tp = TextPainter(text: TextSpan(text: t, style: style), textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  bool _isMultiple(double v, double step) {
    final r = v / step;
    return (r - r.round()).abs() < 1e-6;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final axis = Paint()
      ..color = palette.axis
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final grid = Paint()
      ..color = palette.grid
      ..strokeWidth = 1.5;

    // شعاع المتباينة تحت الخط.
    if (ray != null) {
      final bx = _x(ray!.boundary, size);
      final endX = ray!.toRight ? size.width - 6 : 6.0;
      final p = Paint()
        ..color = palette.highlight
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(bx, _axisY), Offset(endX, _axisY), p);
      final dir = ray!.toRight ? 1 : -1;
      final head = Path()
        ..moveTo(endX + dir * 4, _axisY)
        ..lineTo(endX - dir * 10, _axisY - 10)
        ..lineTo(endX - dir * 10, _axisY + 10)
        ..close();
      canvas.drawPath(head, Paint()..color = palette.highlight);
    }

    // المحور والعلامات.
    canvas.drawLine(Offset(8, _axisY), Offset(size.width - 8, _axisY), axis);
    final labelStyle = textStyle.copyWith(color: palette.label, fontSize: 12, fontWeight: FontWeight.w600);
    final count = ((max - min) / tickEvery).round();
    for (var i = 0; i <= count; i++) {
      final v = min + i * tickEvery;
      final x = _x(v, size);
      final major = _isMultiple(v, labelEvery);
      final zero = v.abs() < 1e-9;
      canvas.drawLine(Offset(x, _axisY - (major ? 9 : 5)), Offset(x, _axisY + (major ? 9 : 5)),
          zero ? (Paint()..color = palette.axis..strokeWidth = 3) : grid);
      if (major) _text(canvas, NumberLineMath.fmt(v), Offset(x, _axisY + 24), labelStyle);
    }

    // قوس الحركة فوق الخط.
    if (arc != null && arc!.$1 != arc!.$2) {
      final x1 = _x(arc!.$1, size), x2 = _x(arc!.$2, size);
      final top = _axisY - 30 - math.min(26.0, (x2 - x1).abs() / 4);
      final path = Path()
        ..moveTo(x1, _axisY - 12)
        ..quadraticBezierTo((x1 + x2) / 2, top - 18, x2, _axisY - 12);
      canvas.drawPath(
        path,
        Paint()
          ..color = palette.shapeStroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
      final dir = x2 > x1 ? 1 : -1;
      final head = Path()
        ..moveTo(x2, _axisY - 10)
        ..lineTo(x2 - dir * 11, _axisY - 18)
        ..lineTo(x2 - dir * 3, _axisY - 22)
        ..close();
      canvas.drawPath(head, Paint()..color = palette.shapeStroke);
    }

    // النقاط وفقاعات قيمها.
    for (final h in handles) {
      final x = _x(h.value, size);
      final c = Offset(x, _axisY);
      if (h.draggable) canvas.drawCircle(c, 17, Paint()..color = palette.handleRing);
      if (h.hollow) {
        canvas.drawCircle(c, 10, Paint()..color = surface);
        canvas.drawCircle(
            c,
            10,
            Paint()
              ..color = h.color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4);
      } else {
        canvas.drawCircle(c, 11, Paint()..color = h.color);
        canvas.drawCircle(c, 4, Paint()..color = surface);
      }
      final label = NumberLineMath.fmt(h.value);
      final bubbleStyle = textStyle.copyWith(color: surface, fontSize: 13, fontWeight: FontWeight.w700);
      final tp = TextPainter(text: TextSpan(text: label, style: bubbleStyle), textDirection: TextDirection.ltr)..layout();
      final bw = tp.width + 14, bh = tp.height + 6;
      final bx = x.clamp(bw / 2 + 2, size.width - bw / 2 - 2);
      final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(bx, _axisY - 52), width: bw, height: bh), const Radius.circular(10));
      canvas.drawRRect(rect, Paint()..color = h.color);
      tp.paint(canvas, Offset(bx - tp.width / 2, _axisY - 52 - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_NumberLinePainter old) => true;
}
