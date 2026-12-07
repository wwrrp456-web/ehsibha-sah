// رسم «منحنى الدالة» التفاعلي (function_graph). كل درس له وضع يناسبه:
// u6l1 آلة الدالة، u6l2 جدول القيم، u6l3 الميل (نقطتين)، u6l4 الدالة الخطية (m و b)،
// u6l5 قصة رسم (مسافة/زمن)، u6l6 الدالة التربيعية، u6l7 النمو الأسّي.
// الحساب دوال نقية في [FunctionMath].
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import 'interactive_common.dart';
import 'plane_canvas.dart';

enum FunctionMode {
  machine,
  table,
  slope,
  linear,
  story,
  quadratic,
  exponential;

  static FunctionMode forLesson(String lessonId) => switch (lessonId) {
        'u6l2' => table,
        'u6l3' => slope,
        'u6l4' => linear,
        'u6l5' => story,
        'u6l6' => quadratic,
        'u6l7' => exponential,
        _ => machine,
      };
}

abstract final class FunctionMath {
  // ---- نصوص ----
  /// «y = 2x + 1» بصيغة المحتوى (معامل 1 يختفي، والصفر يُحذف).
  static String linearText(num m, num b, {String lhs = 'y', String v = 'x'}) {
    final mt = m == 0 ? '' : (m == 1 ? v : (m == -1 ? '-$v' : '${fmtNum(m)}$v'));
    if (mt.isEmpty) return '$lhs = ${fmtNum(b)}';
    if (b == 0) return '$lhs = $mt';
    return '$lhs = $mt ${b < 0 ? '-' : '+'} ${fmtNum(b.abs())}';
  }

  static String quadraticText(num a, num b, num c) {
    final parts = <String>[];
    String term(num k, String v, {bool first = false}) {
      final body = (k.abs() == 1 && v.isNotEmpty) ? v : '${fmtNum(k.abs())}$v';
      return first ? '${k < 0 ? '-' : ''}$body' : '${k < 0 ? '-' : '+'} $body';
    }

    if (a != 0) parts.add(term(a, 'x²', first: true));
    if (b != 0) parts.add(term(b, 'x', first: parts.isEmpty));
    if (c != 0 || parts.isEmpty) parts.add(term(c, '', first: parts.isEmpty));
    return 'y = ${parts.join(' ')}';
  }

  // ---- خطي ----
  static double linear(num m, num b, double x) => m * x + b;

  /// تقاطع المحور x (null لو أفقي).
  static double? xIntercept(num m, num b) => m == 0 ? null : -b / m;

  static String linearSentence(num m, num b) {
    final dir = m > 0 ? 'يصعد' : (m < 0 ? 'ينزل' : 'أفقي (ما يتغيّر)');
    final xi = xIntercept(m, b);
    return 'الميل ${fmtNum(m)}: الخط $dir. يقطع محور y عند ${fmtNum(b)} (القيمة الابتدائية)${xi == null ? '.' : ' ومحور x عند ${fmtNum(xi)}.'}';
  }

  // ---- آلة الدالة (u6l1) ----
  static const machineM = 3, machineB = 15;
  static int machineOut(int x) => machineM * x + machineB;
  static String machineEquation(int x) => 'f($x) = $machineM × $x + $machineB = ${machineOut(x)}';
  static String machineSentence(int x) => 'ندخل $x كيلو وتطلع تكلفة وحدة بس: ${machineOut(x)} ريال. هذي الدالة f(x) = 3x + 15.';

  // ---- جدول القيم (u6l2) ----
  static String tableSentence(num m, num b) =>
      [for (final x in [0, 1, 2]) 'x = $x → y = ${fmtNum(linear(m, b, x.toDouble()))}'].join('   ،   ');

  // ---- الميل (u6l3) ----
  static double? slope(int x1, int y1, int x2, int y2) => x2 == x1 ? null : (y2 - y1) / (x2 - x1);

  static String slopeEquation(int x1, int y1, int x2, int y2) {
    final m = slope(x1, y1, x2, y2);
    final head = 'm = ($y2 - $y1) ÷ ($x2 - $x1)';
    return m == null ? '$head = غير معرّف' : '$head = ${fmtNum(m)}';
  }

  static String slopeSentence(int x1, int y1, int x2, int y2) {
    final m = slope(x1, y1, x2, y2);
    if (m == null) return 'الخط عمودي: ما نقدر نقسم على صفر، فالميل غير معرّف.';
    final rise = y2 - y1, run = x2 - x1;
    if (m == 0) return 'الخط أفقي: ما يصعد ولا ينزل، فالميل صفر.';
    return 'كل ${run.abs()} خطوات يمين ${rise * run.sign > 0 ? 'يصعد' : 'ينزل'} ${rise.abs()}، وهذا هو الميل.';
  }

  // ---- قصة رسم (u6l5): مسافتك عن البيت (م) مع الزمن (د) ----
  static double story(double t) {
    if (t <= 10) return 50 * t;
    if (t <= 30) return 500;
    return math.max(0, 500 - 50 * (t - 30));
  }

  static String storyPhase(double t) {
    if (t < 10) return 'تطلع من البيت: الخط يصعد (المسافة تزيد).';
    if (t <= 30) return 'واقف في مكانك: الخط أفقي (المسافة ثابتة).';
    return 'راجع للبيت: الخط ينزل (المسافة تنقص).';
  }

  static String storyEquation(int t) => 't = $t → d = ${fmtNum(story(t.toDouble()))}';

  // ---- تربيعي (u6l6) ----
  static double quadratic(num a, num b, num c, double x) => a * x * x + b * x + c;

  /// رأس القطع (null لو a = 0).
  static (double, double)? vertex(num a, num b, num c) {
    if (a == 0) return null;
    final x = -b / (2 * a);
    return (x, quadratic(a, b, c, x));
  }

  static String quadraticEquation(num a, num b, num c, int x) =>
      '${quadraticText(a, b, c)}  →  y($x) = ${fmtNum(quadratic(a, b, c, x.toDouble()))}';

  static String quadraticSentence(num a, num b, num c) {
    final v = vertex(a, b, c);
    if (v == null) return 'لما a = 0 ما فيه x²، فيرجع خط مستقيم مو قطع.';
    return 'القطع يفتح ${a < 0 ? 'لتحت وقمته' : 'لفوق وقاعه'} عند (${fmtNum(v.$1)}, ${fmtNum(v.$2)}).';
  }

  // ---- أسّي (u6l7) ----
  static double exponential(num p, num ratePercent, num t) => (p * math.pow(1 + ratePercent / 100, t)).toDouble();
  static double simple(num p, num ratePercent, num t) => p * (1 + ratePercent / 100 * t);

  /// أس بحروف علوية (³ مثلاً) عشان يتقرأ مع MathText.
  static String sup(int n) => n.toString().split('').map((d) => '⁰¹²³⁴⁵⁶⁷⁸⁹'[int.parse(d)]).join();

  static String exponentialEquation(int p, int r, int t) => '$p × ${fmtNum(1 + r / 100)}${sup(t)} = ${fmtNum(exponential(p, r, t))}';

  static String exponentialSentence(int p, int r, int t) =>
      'كل سنة تتضرب القيمة في ${fmtNum(1 + r / 100)}، فالنمو يتسارع. لو الزيادة ثابتة كل سنة (الخط المتقطع) نوصل ${fmtNum(simple(p, r, t))} بس.';
}

class FunctionGraphInteractive extends StatefulWidget {
  const FunctionGraphInteractive({super.key, required this.lessonId, this.textScale = 1});

  final String lessonId;
  final double textScale;

  @override
  State<FunctionGraphInteractive> createState() => _FunctionGraphState();
}

class _FunctionGraphState extends State<FunctionGraphInteractive> {
  late final FunctionMode mode = FunctionMode.forLesson(widget.lessonId);

  int x = 8; // آلة / قصة / أسّي(t) / تربيعي(x)
  double m = 2, b = 1;
  int qa = -5, qb = 20, qc = 0;
  int rate = 10;
  (int, int) p1 = (1, 2), p2 = (4, 8);

  @override
  void initState() {
    super.initState();
    switch (mode) {
      case FunctionMode.table:
        m = 2;
        b = -1;
      case FunctionMode.story:
        x = 15;
      case FunctionMode.quadratic:
        x = 2;
      case FunctionMode.exponential:
        x = 3;
      default:
        break;
    }
  }

  Widget _num(String label, double v, double min, double max, int div, ValueChanged<double> set) =>
      LabeledSlider(label: label, value: v, min: min, max: max, divisions: div, onChanged: (n) => setState(() => set(n)));

  @override
  Widget build(BuildContext context) {
    final ic = context.colors.interactive;
    late String instruction, big, sentence;
    late PlaneCanvas canvas;
    final controls = <Widget>[];
    switch (mode) {
      case FunctionMode.machine:
        instruction = 'غيّر المسافة وشوف الدالة تعطيك التكلفة.';
        big = FunctionMath.machineEquation(x);
        sentence = FunctionMath.machineSentence(x);
        canvas = PlaneCanvas(
          view: const PlaneView(0, 10, 0, 50, xTick: 1, yTick: 10),
          semanticLabel: 'منحنى f(x) = 3x + 15',
          curves: [PlaneCurve((v) => FunctionMath.machineM * v + FunctionMath.machineB, ic.shapeStroke)],
          segments: [PlaneSegment(x.toDouble(), 0, x.toDouble(), FunctionMath.machineOut(x).toDouble(), ic.highlight)],
          points: [PlanePoint(x: x.toDouble(), y: FunctionMath.machineOut(x).toDouble(), color: ic.highlight, label: '${FunctionMath.machineOut(x)}', draggable: false)],
        );
        controls.add(_num('الكيلوات x', x.toDouble(), 0, 10, 10, (v) => x = v.round()));
      case FunctionMode.table:
        instruction = 'غيّر m و b وشوف الجدول والخط.';
        big = FunctionMath.linearText(m, b);
        sentence = FunctionMath.tableSentence(m, b);
        canvas = PlaneCanvas(
          view: const PlaneView(-5, 5, -5, 5, xTick: 1, yTick: 1),
          semanticLabel: 'منحنى ${FunctionMath.linearText(m, b)}',
          curves: [PlaneCurve((v) => FunctionMath.linear(m, b, v), ic.shapeStroke)],
          points: [
            for (final v in [0, 1, 2])
              PlanePoint(x: v.toDouble(), y: FunctionMath.linear(m, b, v.toDouble()), color: ic.highlight, draggable: false, label: '($v, ${fmtNum(FunctionMath.linear(m, b, v.toDouble()))})'),
          ],
        );
        controls
          ..add(_num('m (الميل)', m, -5, 5, 20, (v) => m = v))
          ..add(_num('b (البداية)', b, -5, 5, 20, (v) => b = v));
      case FunctionMode.slope:
        instruction = 'اسحب النقطتين وشوف الميل (الصعود ÷ الأفقي).';
        big = FunctionMath.slopeEquation(p1.$1, p1.$2, p2.$1, p2.$2);
        sentence = FunctionMath.slopeSentence(p1.$1, p1.$2, p2.$1, p2.$2);
        final sl = FunctionMath.slope(p1.$1, p1.$2, p2.$1, p2.$2);
        canvas = PlaneCanvas(
          view: const PlaneView(-1, 10, -1, 10, xTick: 1, yTick: 1, xLabelEvery: 1),
          semanticLabel: 'خط يمر بنقطتين (${p1.$1}, ${p1.$2}) و (${p2.$1}, ${p2.$2})',
          curves: sl == null ? const [] : [PlaneCurve((v) => p1.$2 + sl * (v - p1.$1), ic.shapeStroke)],
          segments: [
            if (sl == null) PlaneSegment(p1.$1.toDouble(), -1, p1.$1.toDouble(), 10, ic.shapeStroke, dashed: false),
            PlaneSegment(p1.$1.toDouble(), p1.$2.toDouble(), p2.$1.toDouble(), p1.$2.toDouble(), ic.secondaryStroke),
            PlaneSegment(p2.$1.toDouble(), p1.$2.toDouble(), p2.$1.toDouble(), p2.$2.toDouble(), ic.highlight),
          ],
          points: [
            PlanePoint(x: p1.$1.toDouble(), y: p1.$2.toDouble(), color: ic.handle, label: '(${p1.$1}, ${p1.$2})'),
            PlanePoint(x: p2.$1.toDouble(), y: p2.$2.toDouble(), color: ic.secondaryStroke, label: '(${p2.$1}, ${p2.$2})'),
          ],
          onPointChanged: (i, nx, ny) => setState(() => i == 0 ? p1 = (nx.round(), ny.round()) : p2 = (nx.round(), ny.round())),
        );
      case FunctionMode.linear:
        instruction = 'حرّك m و b وشوف الخط يميل ويطلع وينزل.';
        big = FunctionMath.linearText(m, b);
        sentence = FunctionMath.linearSentence(m, b);
        canvas = PlaneCanvas(
          view: const PlaneView(-6, 6, -6, 6, xTick: 1, yTick: 1, xLabelEvery: 2, yLabelEvery: 2),
          semanticLabel: 'منحنى ${FunctionMath.linearText(m, b)}',
          curves: [PlaneCurve((v) => FunctionMath.linear(m, b, v), ic.shapeStroke)],
          points: [PlanePoint(x: 0, y: b, color: ic.highlight, label: 'b = ${fmtNum(b)}', draggable: false)],
        );
        controls
          ..add(_num('m (الميل)', m, -5, 5, 20, (v) => m = v))
          ..add(_num('b (البداية)', b, -5, 5, 20, (v) => b = v));
      case FunctionMode.story:
        instruction = 'حرّك الوقت وشوف وين صرت في القصة.';
        big = FunctionMath.storyEquation(x);
        sentence = FunctionMath.storyPhase(x.toDouble());
        canvas = PlaneCanvas(
          view: const PlaneView(0, 40, 0, 600, xTick: 5, yTick: 100, xLabelEvery: 2),
          semanticLabel: 'رسم المسافة عن البيت مع الزمن',
          curves: [PlaneCurve(FunctionMath.story, ic.shapeStroke)],
          points: [PlanePoint(x: x.toDouble(), y: FunctionMath.story(x.toDouble()), color: ic.highlight, label: '${fmtNum(FunctionMath.story(x.toDouble()))} م', draggable: false)],
        );
        controls.add(_num('الدقيقة', x.toDouble(), 0, 40, 40, (v) => x = v.round()));
      case FunctionMode.quadratic:
        instruction = 'حرّك a و b و c وشوف القطع يتغيّر.';
        big = FunctionMath.quadraticEquation(qa, qb, qc, x);
        sentence = FunctionMath.quadraticSentence(qa, qb, qc);
        final vx = FunctionMath.vertex(qa, qb, qc);
        canvas = PlaneCanvas(
          view: const PlaneView(-2, 6, -20, 30, xTick: 1, yTick: 10),
          semanticLabel: 'منحنى ${FunctionMath.quadraticText(qa, qb, qc)}',
          curves: [PlaneCurve((v) => FunctionMath.quadratic(qa, qb, qc, v), ic.shapeStroke)],
          points: [
            if (vx != null) PlanePoint(x: vx.$1, y: vx.$2, color: ic.secondaryStroke, label: 'القمة', draggable: false),
            PlanePoint(x: x.toDouble(), y: FunctionMath.quadratic(qa, qb, qc, x.toDouble()), color: ic.highlight, draggable: false),
          ],
        );
        controls
          ..add(_num('a', qa.toDouble(), -5, 5, 10, (v) => qa = v.round()))
          ..add(_num('b', qb.toDouble(), -20, 20, 40, (v) => qb = v.round()))
          ..add(_num('c', qc.toDouble(), -10, 10, 20, (v) => qc = v.round()))
          ..add(_num('x', x.toDouble(), -2, 6, 8, (v) => x = v.round()));
      case FunctionMode.exponential:
        const principal = 1000;
        instruction = 'غيّر نسبة العائد والسنوات وقارن النمو بالزيادة الثابتة.';
        big = FunctionMath.exponentialEquation(principal, rate, x);
        sentence = FunctionMath.exponentialSentence(principal, rate, x);
        final top = math.max(FunctionMath.exponential(principal, rate, 10), principal * 1.5);
        final ymax = (top / 500).ceil() * 500.0;
        canvas = PlaneCanvas(
          view: PlaneView(0, 10, 0, ymax, xTick: 1, yTick: ymax / 5, xLabelEvery: 1),
          semanticLabel: 'نمو أسّي: ${FunctionMath.exponentialEquation(principal, rate, x)}',
          curves: [
            PlaneCurve((v) => FunctionMath.simple(principal, rate, v), ic.secondaryStroke, width: 2.5, dashed: true),
            PlaneCurve((v) => FunctionMath.exponential(principal, rate, v), ic.shapeStroke),
          ],
          points: [PlanePoint(x: x.toDouble(), y: FunctionMath.exponential(principal, rate, x), color: ic.highlight, draggable: false)],
        );
        controls
          ..add(_num('العائد %', rate.toDouble(), 0, 30, 30, (v) => rate = v.round()))
          ..add(_num('السنوات', x.toDouble(), 0, 10, 10, (v) => x = v.round()));
    }
    return InteractiveShell(
      instruction: instruction,
      canvas: canvas,
      controls: controls,
      big: big,
      sentence: sentence,
      textScale: widget.textScale,
    );
  }
}
