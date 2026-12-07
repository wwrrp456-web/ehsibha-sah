// رسم «الأعمدة والبيانات» التفاعلي (bar_chart). الدروس: u5l2 (المتوسط)،
// u5l3 (الوسيط والمنوال)، u5l4 (المدى)، u5l5 (الرسم الدائري).
// المتعلّم يسحب الأعمدة (أو المنزلقات) ويشوف الإحصاء يتغيّر. الحساب في [StatsMath].
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import 'interactive_common.dart';

enum StatsMode {
  mean,
  medianMode,
  range,
  pie;

  static StatsMode forLesson(String lessonId) => switch (lessonId) {
        'u5l3' => medianMode,
        'u5l4' => range,
        'u5l5' => pie,
        _ => mean,
      };
}

abstract final class StatsMath {
  static const defaults = <StatsMode, List<int>>{
    StatsMode.mean: [15, 20, 10, 25, 30],
    StatsMode.medianMode: [7, 3, 9, 3, 5, 8],
    StatsMode.range: [28, 31, 35, 30, 41, 33, 29],
  };

  static double mean(List<int> v) => v.isEmpty ? 0 : v.fold<int>(0, (a, b) => a + b) / v.length;

  static List<int> sorted(List<int> v) => [...v]..sort();

  static double median(List<int> v) {
    if (v.isEmpty) return 0;
    final s = sorted(v), n = s.length;
    return n.isOdd ? s[n ~/ 2].toDouble() : (s[n ~/ 2 - 1] + s[n ~/ 2]) / 2;
  }

  /// المنوال: القيم الأكثر تكراراً (فاضي لو ما فيه تكرار).
  static List<int> modes(List<int> v) {
    final counts = <int, int>{};
    for (final x in v) {
      counts[x] = (counts[x] ?? 0) + 1;
    }
    final top = counts.values.fold<int>(0, math.max);
    if (top < 2) return [];
    return ([for (final e in counts.entries) if (e.value == top) e.key]..sort());
  }

  static int range(List<int> v) => v.isEmpty ? 0 : v.reduce(math.max) - v.reduce(math.min);

  static String meanEquation(List<int> v) =>
      '(${v.join(' + ')}) ÷ ${v.length} = ${fmtNum(mean(v))}';

  static String meanSentence(List<int> v) =>
      'نجمع كل القيم (${v.fold<int>(0, (a, b) => a + b)}) ونقسم على عددها (${v.length}). الخط المتقطع هو المتوسط، ولو وزّعنا الكل بالتساوي كل عمود يصير بطوله.';

  static String medianEquation(List<int> v) => sorted(v).join(', ');

  static String medianSentence(List<int> v) {
    final m = modes(v);
    final mode = m.isEmpty ? 'ما فيه منوال (ما في قيمة تتكرر)' : 'المنوال ${m.join(' و')} (الأكثر تكراراً)';
    return 'رتّبنا القيم، فالوسيط ${fmtNum(median(v))} (اللي في النص)، و$mode.';
  }

  static String rangeEquation(List<int> v) => '${v.reduce(math.max)} - ${v.reduce(math.min)} = ${range(v)}';

  static String rangeSentence(List<int> v) =>
      'المدى = أكبر قيمة - أصغر قيمة. كل ما كبر المدى كانت القيم أكثر تشتتاً.';

  // الرسم الدائري.
  static int total(List<int> v) => v.fold<int>(0, (a, b) => a + b);
  static double angle(int value, int total) => total == 0 ? 0 : value / total * 360;
  static double percent(int value, int total) => total == 0 ? 0 : value / total * 100;

  static String pieEquation(int value, int total) => '$value ÷ $total × 360° = ${fmtNum(angle(value, total), decimals: 1)}°';

  static String pieSentence(String name, int value, int total) =>
      'قطاع $name يمثل ${fmtNum(percent(value, total), decimals: 1)}% من المجموع ($total)، فزاويته جزء من 360° بنفس النسبة.';
}

class BarChartInteractive extends StatefulWidget {
  const BarChartInteractive({super.key, required this.lessonId, this.textScale = 1});

  final String lessonId;
  final double textScale;

  @override
  State<BarChartInteractive> createState() => _BarChartState();
}

class _BarChartState extends State<BarChartInteractive> {
  late final StatsMode mode = StatsMode.forLesson(widget.lessonId);
  late List<int> values = mode == StatsMode.pie ? [400, 200, 150, 250] : [...StatsMath.defaults[mode]!];
  int selected = 0; // للدائري
  int? _col;

  static const _cats = ['أكل', 'مواصلات', 'ترفيه', 'ادخار'];

  int get _maxV => switch (mode) { StatsMode.mean => 40, StatsMode.medianMode => 12, _ => 50 };

  void _setFrom(Offset o, Size size) {
    final col = _col;
    if (col == null) return;
    final plotH = size.height - _BarsPainter.padTop - _BarsPainter.padBottom;
    final t = ((size.height - _BarsPainter.padBottom - o.dy) / plotH).clamp(0.0, 1.0);
    final v = (t * _maxV).round();
    if (v != values[col]) setState(() => values[col] = v);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.colors.interactive;
    if (mode == StatsMode.pie) return _pie(context, p);
    final (instruction, big, sentence) = switch (mode) {
      StatsMode.mean => ('اسحب الأعمدة وشوف المتوسط وين يقع.', StatsMath.meanEquation(values), StatsMath.meanSentence(values)),
      StatsMode.medianMode => ('اسحب الأعمدة وشوف الوسيط والمنوال.', StatsMath.medianEquation(values), StatsMath.medianSentence(values)),
      _ => ('اسحب الأعمدة وشوف الأكبر والأصغر والمدى بينهم.', StatsMath.rangeEquation(values), StatsMath.rangeSentence(values)),
    };
    final modes = mode == StatsMode.medianMode ? StatsMath.modes(values) : <int>[];
    final lineValue = switch (mode) {
      StatsMode.mean => StatsMath.mean(values),
      StatsMode.medianMode => StatsMath.median(values),
      _ => null,
    };
    return InteractiveShell(
      instruction: instruction,
      canvas: Semantics(
        label: 'أعمدة قيمها ${values.join('، ')}',
        child: InteractiveFrame(
          height: 230,
          child: LayoutBuilder(builder: (context, c) {
            final size = Size(c.maxWidth, 230);
            return DragSurface(
              onDown: (o) {
                final w = size.width - _BarsPainter.padLeft - 12;
                final col = ((o.dx - _BarsPainter.padLeft) / w * values.length).floor();
                _col = col.clamp(0, values.length - 1);
                _setFrom(o, size);
              },
              onMove: (o) => _setFrom(o, size),
              onUp: () => _col = null,
              child: CustomPaint(
                size: size,
                painter: _BarsPainter(
                  values: values,
                  maxV: _maxV,
                  lineValue: lineValue,
                  highlightValues: modes,
                  extremes: mode == StatsMode.range,
                  palette: p,
                  textStyle: context.type.label,
                ),
              ),
            );
          }),
        ),
      ),
      big: big,
      sentence: sentence,
      textScale: widget.textScale,
    );
  }

  Widget _pie(BuildContext context, TokenInteractivePalette p) {
    final total = StatsMath.total(values);
    final colors = [p.handle, p.highlight, p.secondaryStroke, p.axis.withValues(alpha: 0.55)];
    return InteractiveShell(
      instruction: 'غيّر المصروفات واختر قطاع، وشوف زاويته في الدائرة.',
      canvas: Semantics(
        label: 'رسم دائري مجموعه $total',
        child: InteractiveFrame(
          height: 210,
          child: CustomPaint(size: Size.infinite, painter: _PiePainter(values, selected, colors, p, context.type.label, Theme.of(context).colorScheme.surface)),
        ),
      ),
      controls: [
        Wrap(spacing: AppSpacing.xs, children: [
          for (var i = 0; i < _cats.length; i++)
            ChoiceChip(
              avatar: CircleAvatar(backgroundColor: colors[i], radius: 6),
              label: Text(_cats[i]),
              selected: selected == i,
              onSelected: (_) => setState(() => selected = i),
            ),
        ]),
        LabeledSlider(
          label: _cats[selected],
          value: values[selected].toDouble(),
          min: 0,
          max: 1000,
          divisions: 20,
          onChanged: (v) => setState(() => values[selected] = v.round()),
        ),
      ],
      big: StatsMath.pieEquation(values[selected], total),
      sentence: StatsMath.pieSentence(_cats[selected], values[selected], total),
      textScale: widget.textScale,
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.values,
    required this.maxV,
    required this.lineValue,
    required this.highlightValues,
    required this.extremes,
    required this.palette,
    required this.textStyle,
  });

  final List<int> values;
  final int maxV;
  final double? lineValue;
  final List<int> highlightValues;
  final bool extremes;
  final TokenInteractivePalette palette;
  final TextStyle textStyle;

  static const padLeft = 30.0, padTop = 14.0, padBottom = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    final plotH = size.height - padTop - padBottom;
    final plotW = size.width - padLeft - 12;
    double y(num v) => size.height - padBottom - v / maxV * plotH;
    final label = canvasLabelStyle(textStyle, palette, size: 11);
    final grid = Paint()
      ..color = palette.grid
      ..strokeWidth = 1.2;
    final step = maxV <= 12 ? 2 : 10;
    for (var g = 0; g <= maxV; g += step) {
      canvas.drawLine(Offset(padLeft, y(g)), Offset(size.width - 12, y(g)), grid);
      paintCenteredText(canvas, '$g', Offset(padLeft - 14, y(g)), label);
    }
    canvas.drawLine(
        Offset(padLeft, y(0)),
        Offset(size.width - 12, y(0)),
        Paint()
          ..color = palette.axis
          ..strokeWidth = 2.2);
    final n = values.length;
    final slot = plotW / n;
    final maxVal = values.reduce(math.max), minVal = values.reduce(math.min);
    for (var i = 0; i < n; i++) {
      final v = values[i];
      final isHi = highlightValues.contains(v);
      final isExt = extremes && (v == maxVal || v == minVal) && maxVal != minVal;
      final color = isHi ? palette.highlight : (isExt ? (v == maxVal ? palette.highlight : palette.secondaryStroke) : palette.handle);
      final r = RRect.fromRectAndCorners(
        Rect.fromLTRB(padLeft + i * slot + slot * 0.15, y(v), padLeft + (i + 1) * slot - slot * 0.15, y(0)),
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
      );
      canvas.drawRRect(r, Paint()..color = color);
      paintCenteredText(canvas, '$v', Offset(padLeft + (i + 0.5) * slot, math.min(y(v) - 10, y(0) - 12)), canvasLabelStyle(textStyle, palette, size: 12));
      paintCenteredText(canvas, '${i + 1}', Offset(padLeft + (i + 0.5) * slot, y(0) + 12), label);
    }
    if (lineValue != null) {
      final yy = y(lineValue!);
      final dash = Paint()
        ..color = palette.axis
        ..strokeWidth = 2.5;
      for (var x = padLeft; x < size.width - 12; x += 12) {
        canvas.drawLine(Offset(x, yy), Offset(math.min(x + 6, size.width - 12), yy), dash);
      }
      paintCenteredText(canvas, fmtNum(lineValue!), Offset(size.width - 26, yy - 10), canvasLabelStyle(textStyle, palette, size: 12));
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) => true;
}

class _PiePainter extends CustomPainter {
  _PiePainter(this.values, this.selected, this.colors, this.palette, this.textStyle, this.surface);

  final List<int> values;
  final int selected;
  final List<Color> colors;
  final TokenInteractivePalette palette;
  final TextStyle textStyle;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final total = StatsMath.total(values);
    final r = math.min(size.width, size.height) / 2 - 22;
    final center = size.center(Offset.zero);
    if (total == 0) {
      canvas.drawCircle(center, r, Paint()..color = palette.grid);
      return;
    }
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * math.pi;
      final mid = start + sweep / 2;
      final c = center + (i == selected ? Offset(math.cos(mid), math.sin(mid)) * 8 : Offset.zero);
      final rect = Rect.fromCircle(center: c, radius: r);
      canvas.drawArc(rect, start, sweep, true, Paint()..color = colors[i]);
      canvas.drawArc(
          rect,
          start,
          sweep,
          true,
          Paint()
            ..color = surface
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5);
      if (sweep > 0.35) {
        paintCenteredText(canvas, '${fmtNum(StatsMath.angle(values[i], total), decimals: 0)}°', c + Offset(math.cos(mid), math.sin(mid)) * (r * 0.62),
            canvasLabelStyle(textStyle, palette, size: 13, color: surface));
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_PiePainter old) => true;
}
