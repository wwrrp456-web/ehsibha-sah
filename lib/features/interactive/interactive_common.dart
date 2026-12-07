// أدوات مشتركة لبطاقات «جرّب بنفسك»: الهيكل (تعليمة + رسم + تحكّم + قراءة النتيجة)،
// صف المنزلق، والمُخطِّط النصي. كل الألوان من context.colors (الدستور).
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show EagerGestureRecognizer;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/math_text.dart';

/// عدد بصيغة المحتوى (بدون أصفار زايدة، والسالب بشرطة عادية).
String fmtNum(num v, {int decimals = 2}) {
  final f = math.pow(10, decimals);
  final r = (v * f).round() / f;
  if (r == r.roundToDouble()) return r.round().toString();
  var s = r.toStringAsFixed(decimals);
  while (s.endsWith('0')) {
    s = s.substring(0, s.length - 1);
  }
  return s;
}

/// المقاس الأكبر قسمة (للكسور).
int gcd(int a, int b) {
  a = a.abs();
  b = b.abs();
  while (b != 0) {
    final t = a % b;
    a = b;
    b = t;
  }
  return a;
}

/// هيكل البطاقة: تعليمة قصيرة، الرسم، التحكّم، ثم القراءة الحيّة.
class InteractiveShell extends StatelessWidget {
  const InteractiveShell({
    super.key,
    required this.instruction,
    required this.canvas,
    required this.big,
    required this.sentence,
    this.controls = const [],
    this.textScale = 1,
  });

  final String instruction;
  final Widget canvas;
  final List<Widget> controls;
  final String big;
  final String sentence;
  final double textScale;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 72),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(instruction, style: context.type.body.copyWith(color: context.colors.textSecondary)),
            const SizedBox(height: AppSpacing.sm),
            canvas,
            for (final c in controls) ...[const SizedBox(height: AppSpacing.xs), c],
            const SizedBox(height: AppSpacing.md),
            ReadoutCard(big: big, sentence: sentence, textScale: textScale),
          ],
        ),
      );
}

/// بطاقة النتيجة: معادلة كبيرة LTR وجملة شرح تحتها.
class ReadoutCard extends StatelessWidget {
  const ReadoutCard({super.key, required this.big, required this.sentence, this.textScale = 1});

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
            child: MathText(big,
                key: const ValueKey('ix-big'),
                textAlign: TextAlign.center,
                style: context.type.headline.copyWith(color: scheme.onPrimaryContainer, fontSize: 26 * textScale)),
          ),
          const SizedBox(height: AppSpacing.xs),
          MathText(sentence,
              key: const ValueKey('ix-sentence'),
              style: context.type.body.copyWith(color: scheme.onPrimaryContainer, fontSize: 16 * textScale),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// إطار الرسم: خلفية canvas من الهوية وحواف دائرية.
class InteractiveFrame extends StatelessWidget {
  const InteractiveFrame({super.key, required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: Container(
          height: height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: context.colors.interactive.canvas,
            borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
          ),
          child: child,
        ),
      );
}

/// منزلق بعنوان وقيمة (LTR، الأكبر يمين).
class LabeledSlider extends StatelessWidget {
  const LabeledSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
    this.display,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final String? display;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          SizedBox(
            width: 76,
            child: Text(label, style: context.type.label.copyWith(color: context.colors.textSecondary)),
          ),
          Expanded(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                divisions: divisions,
                semanticFormatterCallback: (v) => '$label ${fmtNum(v)}',
                onChanged: onChanged,
              ),
            ),
          ),
          SizedBox(
            width: 52,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(display ?? fmtNum(value),
                  textAlign: TextAlign.center, style: context.type.title.copyWith(color: Theme.of(context).colorScheme.onSurface)),
            ),
          ),
        ],
      );
}

/// عدّاد (- قيمة +) لقيمة صحيحة.
class StepperRow extends StatelessWidget {
  const StepperRow({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(label, style: context.type.label.copyWith(color: context.colors.textSecondary))),
          IconButton.filledTonal(
            tooltip: 'أقل ($label)',
            onPressed: value > min ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove),
          ),
          SizedBox(
            width: 52,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text('$value',
                  textAlign: TextAlign.center, style: context.type.title.copyWith(color: Theme.of(context).colorScheme.onSurface)),
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'أكثر ($label)',
            onPressed: value < max ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add),
          ),
        ],
      );
}

/// يرسم نصاً مركزه عند [center].
void paintCenteredText(Canvas canvas, String text, Offset center, TextStyle style, {double? maxWidth}) {
  final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr);
  tp.layout(maxWidth: maxWidth ?? double.infinity);
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}

/// نمط نص الرسم (حجم صغير بلون label من الهوية).
TextStyle canvasLabelStyle(TextStyle base, TokenInteractivePalette p, {double size = 12, Color? color}) =>
    base.copyWith(color: color ?? p.label, fontSize: size, fontWeight: FontWeight.w600);

/// سطح سحب: يلتقط اللمسة فوراً (فما يسحب التمرير الصفحة) ويرسل أحداث المؤشر.
class DragSurface extends StatelessWidget {
  const DragSurface({super.key, required this.onDown, required this.onMove, this.onUp, required this.child});

  final ValueChanged<Offset> onDown;
  final ValueChanged<Offset> onMove;
  final VoidCallback? onUp;
  final Widget child;

  @override
  Widget build(BuildContext context) => RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
            EagerGestureRecognizer.new,
            (_) {},
          ),
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => onDown(e.localPosition),
          onPointerMove: (e) => onMove(e.localPosition),
          onPointerUp: (_) => onUp?.call(),
          onPointerCancel: (_) => onUp?.call(),
          child: child,
        ),
      );
}
