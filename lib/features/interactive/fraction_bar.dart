// رسم «شريط الكسور» التفاعلي (fraction_bar). الدروس: u2l1 (مفهوم الكسر)،
// u2l2 (التبسيط والتكافؤ)، u2l3 (جمع وطرح)، u2l4 (ضرب وقسمة)، u2l6 (التحويل).
// الحساب دوال نقية في [FractionMath] (مختبرة)، والرسم CustomPainter.
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import 'interactive_common.dart';

enum FractionMode {
  concept,
  simplify,
  addSub,
  mulDiv,
  convert;

  static FractionMode forLesson(String lessonId) => switch (lessonId) {
        'u2l2' => simplify,
        'u2l3' => addSub,
        'u2l4' => mulDiv,
        'u2l6' => convert,
        _ => concept,
      };
}

/// الحساب والجمل (نقية).
abstract final class FractionMath {
  static int lcm(int a, int b) => a == 0 || b == 0 ? 0 : (a ~/ gcd(a, b)) * b;

  /// كسر مبسّط كنص: «3/4» أو عدد صحيح لو المقام 1.
  static String frac(int n, int d) {
    if (d < 0) return frac(-n, -d);
    final g = gcd(n, d);
    final nn = g == 0 ? n : n ~/ g, dd = g == 0 ? d : d ~/ g;
    return dd == 1 ? '$nn' : '$nn/$dd';
  }

  /// كسر بدون تبسيط.
  static String raw(int n, int d) => '$n/$d';

  /// عدد كسري: 11/4 ← «2 3/4»، و8/4 ← «2»، و3/4 ← «3/4».
  static String mixed(int n, int d) {
    final whole = n ~/ d, rem = n % d;
    if (rem == 0) return '$whole';
    return whole == 0 ? '$rem/$d' : '$whole $rem/$d';
  }

  static String conceptEquation(int n, int d) => n >= d ? '$n/$d = ${mixed(n, d)}' : '$n/$d';

  static String conceptSentence(int n, int d) {
    final base = 'قسمنا الواحد لـ $d أجزاء متساوية وأخذنا $n';
    if (n < d) return '$base: يعني $n من $d.';
    final whole = n ~/ d, rem = n % d;
    return rem == 0
        ? '$base: يعني $whole كاملين بالضبط.'
        : '$base: يعني $whole كامل و$rem أجزاء زيادة، والاسم: عدد كسري.';
  }

  static String simplifyEquation(int n, int d) => '$n/$d = ${frac(n, d)}';

  static String simplifySentence(int n, int d) {
    final g = gcd(n, d);
    if (g == 1) return 'ما يتبسّط: ما فيه عدد يقسم $n و$d غير 1.';
    return 'قسمنا الرقمين على $g (أكبر عدد يقسمهما)، فصار ${n ~/ g}/${d ~/ g} بنفس القيمة.';
  }

  /// جمع/طرح: النتيجة بمقام مشترك [lcm] (البسط ممكن يكون سالب).
  static ({int common, int a, int b, int result}) addSub(int n1, int d1, int n2, int d2, bool add) {
    final l = lcm(d1, d2);
    final a = n1 * (l ~/ d1), b = n2 * (l ~/ d2);
    return (common: l, a: a, b: b, result: add ? a + b : a - b);
  }

  static String addSubEquation(int n1, int d1, int n2, int d2, bool add) {
    final r = addSub(n1, d1, n2, d2, add);
    final op = add ? '+' : '-';
    final res = raw(r.result, r.common);
    final simple = frac(r.result, r.common);
    return '$n1/$d1 $op $n2/$d2 = ${r.a}/${r.common} $op ${r.b}/${r.common} = $res${simple != res ? ' = $simple' : ''}';
  }

  static String addSubSentence(int d1, int d2) => d1 == d2
      ? 'المقامات نفسها، فنجمع أو نطرح البسط بس.'
      : 'نوحّد المقامات أول: المقام المشترك ${lcm(d1, d2)} (أصغر عدد يقبل القسمة على $d1 و$d2).';

  static String mulEquation(int n1, int d1, int n2, int d2) {
    final r = frac(n1 * n2, d1 * d2);
    final plain = raw(n1 * n2, d1 * d2);
    return '$n1/$d1 × $n2/$d2 = $plain${r != plain ? ' = $r' : ''}';
  }

  static String mulSentence(int n1, int d1, int n2, int d2) =>
      'نضرب البسط في البسط (${n1 * n2}) والمقام في المقام (${d1 * d2}). المربع المظلل مرتين هو الناتج.';

  /// عدد الأجزاء من الكسر p/q داخل [w] واحدات: w ÷ p/q = w × q/p.
  static String divEquation(int w, int p, int q) => '$w ÷ $p/$q = $w × $q/$p = ${frac(w * q, p)}';

  static String divSentence(int w, int p, int q) {
    final whole = (w * q) ~/ p;
    final rem = (w * q) % p;
    return rem == 0
        ? 'يتسع $whole مرة بالضبط: القسمة على كسر = الضرب في مقلوبه.'
        : 'يتسع $whole مرة وشوية زيادة (القطعة الأخيرة ناقصة).';
  }

  /// العشري: دقيق لو يطلع بثلاث خانات أو أقل.
  static ({String text, bool exact}) decimal(int n, int d) {
    final exact = (n * 1000) % d == 0;
    return (text: fmtNum(n / d, decimals: 3), exact: exact);
  }

  static ({String text, bool exact}) percent(int n, int d) {
    final exact = (n * 100) % d == 0;
    return (text: fmtNum(n * 100 / d, decimals: 1), exact: exact);
  }

  static String convertEquation(int n, int d) {
    final dec = decimal(n, d), pct = percent(n, d);
    return '$n/$d ${dec.exact ? '=' : '≈'} ${dec.text} ${pct.exact ? '=' : '≈'} ${pct.text}%';
  }

  static String convertSentence(int n, int d) =>
      'نقسم البسط على المقام ($n ÷ $d) فيطلع العشري، ونضربه في 100 فيطلع المئوي.';

  /// صفوف الشريط: كل صف [parts] خانة، والخانات تتلوّن بالتتابع حسب [counts]
  /// (الفئة 1 ثم 2). يمتد لصفوف إضافية لو المجموع أكبر من واحد صحيح.
  static List<List<int>> rows(int parts, List<int> counts, {int minRows = 1}) {
    final total = counts.fold<int>(0, (a, b) => a + b);
    final nRows = ((total + parts - 1) ~/ parts).clamp(minRows, 4);
    final cells = <int>[];
    for (var c = 0; c < counts.length; c++) {
      cells.addAll(List.filled(counts[c], c + 1));
    }
    return [
      for (var r = 0; r < nRows; r++)
        [for (var i = 0; i < parts; i++) (r * parts + i < cells.length) ? cells[r * parts + i] : 0],
    ];
  }
}

/// بطاقة «جرّب بنفسك» لشريط الكسور.
class FractionBarInteractive extends StatefulWidget {
  const FractionBarInteractive({super.key, required this.lessonId, this.textScale = 1});

  final String lessonId;
  final double textScale;

  @override
  State<FractionBarInteractive> createState() => _FractionBarState();
}

class _FractionBarState extends State<FractionBarInteractive> {
  late final FractionMode mode = FractionMode.forLesson(widget.lessonId);
  late int n, d, n2, d2;
  bool add = true; // addSub
  bool multiply = true; // mulDiv
  int w = 3, p = 3, q = 4; // القسمة

  @override
  void initState() {
    super.initState();
    final init = switch (mode) {
      FractionMode.concept => (11, 4, 1, 2),
      FractionMode.simplify => (18, 24, 1, 2),
      FractionMode.addSub => (1, 2, 1, 3),
      FractionMode.mulDiv => (1, 2, 3, 4),
      FractionMode.convert => (2, 5, 1, 2),
    };
    n = init.$1;
    d = init.$2;
    n2 = init.$3;
    d2 = init.$4;
  }

  void _setD(int v, {int maxN = 3}) => setState(() {
        d = v;
        n = n.clamp(0, v * maxN);
      });

  @override
  Widget build(BuildContext context) {
    late String instruction, big, sentence;
    Widget canvas;
    final controls = <Widget>[];
    switch (mode) {
      case FractionMode.concept:
        instruction = 'غيّر البسط والمقام وشوف كم جزء نأخذ من كم.';
        big = FractionMath.conceptEquation(n, d);
        sentence = FractionMath.conceptSentence(n, d);
        canvas = _Bars(rows: FractionMath.rows(d, [n]));
        controls
          ..add(StepperRow(label: 'البسط (فوق)', value: n, min: 0, max: d * 3, onChanged: (v) => setState(() => n = v)))
          ..add(StepperRow(label: 'المقام (تحت)', value: d, min: 1, max: 12, onChanged: _setD));
      case FractionMode.simplify:
        instruction = 'غيّر الكسر وشوف شريطه الأصلي وشريطه بعد التبسيط.';
        final g = gcd(n, d);
        big = FractionMath.simplifyEquation(n, d);
        sentence = FractionMath.simplifySentence(n, d);
        canvas = _Bars(rows: [
          ...FractionMath.rows(d, [n]),
          ...FractionMath.rows(d ~/ g, [n ~/ g]),
        ]);
        controls
          ..add(StepperRow(label: 'البسط', value: n, min: 1, max: d, onChanged: (v) => setState(() => n = v)))
          ..add(StepperRow(label: 'المقام', value: d, min: 2, max: 24, onChanged: (v) => _setD(v, maxN: 1)));
      case FractionMode.addSub:
        instruction = 'اختر جمع أو طرح، وغيّر الكسرين وشوف المقام المشترك.';
        final r = FractionMath.addSub(n, d, n2, d2, add);
        big = FractionMath.addSubEquation(n, d, n2, d2, add);
        sentence = FractionMath.addSubSentence(d, d2);
        final result = r.result < 0 ? <int>[] : (add ? [r.a, r.b] : [r.result, r.b]);
        canvas = _Bars(rows: [
          ...FractionMath.rows(d, [n]),
          ...FractionMath.rows(d2, [n2]),
          ...FractionMath.rows(r.common, result),
        ]);
        controls
          ..add(Align(
            alignment: AlignmentDirectional.centerStart,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [ButtonSegment(value: true, label: Text('جمع +')), ButtonSegment(value: false, label: Text('طرح -'))],
              selected: {add},
              onSelectionChanged: (v) => setState(() => add = v.first),
            ),
          ))
          ..add(StepperRow(label: 'بسط الأول', value: n, min: 0, max: d, onChanged: (v) => setState(() => n = v)))
          ..add(StepperRow(label: 'مقام الأول', value: d, min: 1, max: 8, onChanged: (v) => setState(() {
                d = v;
                n = n.clamp(0, v);
              })))
          ..add(StepperRow(label: 'بسط الثاني', value: n2, min: 0, max: d2, onChanged: (v) => setState(() => n2 = v)))
          ..add(StepperRow(label: 'مقام الثاني', value: d2, min: 1, max: 8, onChanged: (v) => setState(() {
                d2 = v;
                n2 = n2.clamp(0, v);
              })));
      case FractionMode.mulDiv:
        instruction = multiply ? 'اضرب كسرين: العمود والصف المظللين يتقاطعون في الناتج.' : 'كم مرة يتسع الكسر داخل العدد؟';
        if (multiply) {
          big = FractionMath.mulEquation(n, d, n2, d2);
          sentence = FractionMath.mulSentence(n, d, n2, d2);
          canvas = _AreaModel(cols: d, rows: d2, fillCols: n, fillRows: n2);
        } else {
          big = FractionMath.divEquation(w, p, q);
          sentence = FractionMath.divSentence(w, p, q);
          final cells = <int>[
            for (var i = 0; i < w * q; i++) (i ~/ p + 1) * p <= w * q ? (i ~/ p).isEven ? 1 : 2 : 0,
          ];
          canvas = _Bars(rows: [
            for (var r = 0; r < w; r++) [for (var i = 0; i < q; i++) cells[r * q + i]],
          ]);
        }
        controls.add(Align(
          alignment: AlignmentDirectional.centerStart,
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [ButtonSegment(value: true, label: Text('ضرب ×')), ButtonSegment(value: false, label: Text('قسمة ÷'))],
            selected: {multiply},
            onSelectionChanged: (v) => setState(() => multiply = v.first),
          ),
        ));
        if (multiply) {
          controls
            ..add(StepperRow(label: 'بسط الأول', value: n, min: 0, max: d, onChanged: (v) => setState(() => n = v)))
            ..add(StepperRow(label: 'مقام الأول', value: d, min: 1, max: 6, onChanged: (v) => setState(() {
                  d = v;
                  n = n.clamp(0, v);
                })))
            ..add(StepperRow(label: 'بسط الثاني', value: n2, min: 0, max: d2, onChanged: (v) => setState(() => n2 = v)))
            ..add(StepperRow(label: 'مقام الثاني', value: d2, min: 1, max: 6, onChanged: (v) => setState(() {
                  d2 = v;
                  n2 = n2.clamp(0, v);
                })));
        } else {
          controls
            ..add(StepperRow(label: 'العدد', value: w, min: 1, max: 4, onChanged: (v) => setState(() => w = v)))
            ..add(StepperRow(label: 'بسط الكسر', value: p, min: 1, max: q, onChanged: (v) => setState(() => p = v)))
            ..add(StepperRow(label: 'مقام الكسر', value: q, min: 1, max: 8, onChanged: (v) => setState(() {
                  q = v;
                  p = p.clamp(1, v);
                })));
        }
      case FractionMode.convert:
        instruction = 'غيّر الكسر وشوف عشريه ونسبته المئوية.';
        big = FractionMath.convertEquation(n, d);
        sentence = FractionMath.convertSentence(n, d);
        canvas = _Bars(rows: FractionMath.rows(d, [n]), percent: d == 0 ? 0 : n / d);
        controls
          ..add(StepperRow(label: 'البسط', value: n, min: 0, max: d, onChanged: (v) => setState(() => n = v)))
          ..add(StepperRow(label: 'المقام', value: d, min: 1, max: 20, onChanged: (v) => setState(() {
                d = v;
                n = n.clamp(0, v);
              })));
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

class _Bars extends StatelessWidget {
  const _Bars({required this.rows, this.percent});

  /// كل صف: فئة كل خانة (0 فاضية، 1 أساسي، 2 ثانوي).
  final List<List<int>> rows;

  /// شريط مئوي مستمر تحت الصفوف (0..1).
  final double? percent;

  @override
  Widget build(BuildContext context) {
    final extra = percent == null ? 0 : 1;
    final h = (rows.length + extra) * 40.0 + 24;
    return Semantics(
      label: 'شريط كسور من ${rows.length} صف',
      child: InteractiveFrame(
        height: h,
        child: CustomPaint(
          size: Size.infinite,
          painter: _BarsPainter(rows: rows, percent: percent, palette: context.colors.interactive, textStyle: context.type.label),
        ),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({required this.rows, required this.percent, required this.palette, required this.textStyle});

  final List<List<int>> rows;
  final double? percent;
  final TokenInteractivePalette palette;
  final TextStyle textStyle;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 16.0, barH = 28.0, gap = 12.0;
    final w = size.width - 2 * pad;
    final outline = Paint()
      ..color = palette.axis
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    Color colorOf(int c) => switch (c) {
          1 => palette.handle,
          2 => palette.highlight,
          _ => palette.grid,
        };
    var y = 12.0;
    for (final row in rows) {
      final cw = w / row.length;
      for (var i = 0; i < row.length; i++) {
        final r = Rect.fromLTWH(pad + i * cw, y, cw, barH);
        canvas.drawRect(r, Paint()..color = colorOf(row[i]));
        canvas.drawRect(r, outline);
      }
      y += barH + gap;
    }
    if (percent != null) {
      final r = Rect.fromLTWH(pad, y, w, barH);
      canvas.drawRect(r, Paint()..color = palette.grid);
      canvas.drawRect(Rect.fromLTWH(pad, y, w * percent!, barH), Paint()..color = palette.handle);
      canvas.drawRect(r, outline);
      paintCenteredText(canvas, '${(percent! * 100).round()}%', Offset(pad + w * percent!.clamp(0.08, 0.92), y + barH / 2),
          canvasLabelStyle(textStyle, palette, size: 13, color: palette.canvas));
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) => true;
}

class _AreaModel extends StatelessWidget {
  const _AreaModel({required this.cols, required this.rows, required this.fillCols, required this.fillRows});

  final int cols, rows, fillCols, fillRows;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'مربع مقسوم $cols أعمدة و$rows صفوف',
        child: InteractiveFrame(
          height: 190,
          child: CustomPaint(
            size: Size.infinite,
            painter: _AreaPainter(cols, rows, fillCols, fillRows, context.colors.interactive),
          ),
        ),
      );
}

class _AreaPainter extends CustomPainter {
  _AreaPainter(this.cols, this.rows, this.fillCols, this.fillRows, this.palette);

  final int cols, rows, fillCols, fillRows;
  final TokenInteractivePalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide - 24;
    final left = (size.width - side) / 2, top = (size.height - side) / 2;
    final cw = side / cols, ch = side / rows;
    final outline = Paint()
      ..color = palette.axis
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var c = 0; c < cols; c++) {
      for (var r = 0; r < rows; r++) {
        final inC = c < fillCols, inR = r < fillRows;
        final color = inC && inR
            ? palette.handle
            : inC
                ? palette.handle.withValues(alpha: 0.30)
                : inR
                    ? palette.highlight.withValues(alpha: 0.45)
                    : palette.grid;
        final rect = Rect.fromLTWH(left + c * cw, top + r * ch, cw, ch);
        canvas.drawRect(rect, Paint()..color = color);
        canvas.drawRect(rect, outline);
      }
    }
    canvas.drawRect(
        Rect.fromLTWH(left, top, side, side),
        Paint()
          ..color = palette.axis
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
  }

  @override
  bool shouldRepaint(_AreaPainter old) => true;
}
