import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// نص عربي فيه أرقام ومعادلات: المعادلات تُعرض LTR داخل النص (الدستور III)،
/// والكسور مثل 1/4 تُعرض فوق بعض (قرار تصميم المرحلة 0).
///
/// نفس منطق النموذج المعتمد (design/screens/src/screens.src.js: RUN و frac):
/// أي «مقطع رياضي» (أعداد ومتغيرات وعمليات) يُعزل LTR بـ U+2066…U+2069.
///
/// المعادلة ما تنكسر في نص السطر (طلب سعيد 2026-12-09): كل معادلة تُرسم كقطعة
/// وحدة. لو المعادلة طويلة تنقسم بس عند «=» (وكل جزء يبقى كامل)، ولو جزء ما
/// يكفّيه عرض السطر يصغر شوي بدل ما ينكسر.
class MathText extends StatelessWidget {
  const MathText(this.text, {super.key, this.style, this.textAlign, this.maxLines});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;

  // «ذرّة» رياضية: عدد أو متغير مع أس أو كسر (-3، 2.5، 1/4، x²، x₁، f(x)، |−5|، 30%، 90°، 4!، π)،
  // أو قوسين ما فيهم عربي مثل (n - 2) أو √(a² + b²) (ومستوى قوسين داخلي). القوس اللي فيه عربي يبقى للنص العربي.
  static const _sup = '⁰¹²³⁴⁵⁶⁷⁸⁹ⁿˣ₀₁₂₃₄₅₆₇₈₉';
  static const _paren = '√?\\((?:[^()\\u0600-\\u06FF]|\\([^()\\u0600-\\u06FF]*\\))*\\)[$_sup]*';
  static const _num = '\\|?[-−+√]?(?:\\d+(?:[.,]\\d+)*|[a-zA-Zπ])[a-zA-Zπ0-9$_sup]*(?:$_paren)?(?:\\/\\d+)?[$_sup%°!]*\\|?'
      '|$_paren|\\.\\.\\.|…';
  static final run = RegExp('(?:$_num)(?:\\s*[-−+×÷=<>≤≥≈≠±*/]\\s*(?:؟|$_num))*');
  static final _frac = RegExp(r'(\d+)\/(\d+)');
  static final _equationLike = RegExp('[\\d=+×÷<>≤≥≈≠±*√π$_sup]|\\s[-−]\\s');
  static final _hasSpaceOrOp = RegExp(r'\s|[-−+×÷=<>≤≥≈≠±*/]');
  static final _englishWord = RegExp(r'[A-Za-z]{3,}');

  /// المعادلة اللي أطول من كذا حرف يُسمح لها تنزل سطر بس عند «=».
  static const splitAfter = 20;

  static const _lri = '\u2066';
  static const _pdi = '\u2069';
  static const _wj = '\u2060'; // يمنع فصل علامة الترقيم عن المعادلة

  /// يقسم النص لمقاطع: (نص، هل هو رياضي).
  static List<(String, bool)> segments(String text) {
    final out = <(String, bool)>[];
    var i = 0;
    for (final m in run.allMatches(text)) {
      if (m.start > i) out.add((text.substring(i, m.start), false));
      out.add((m.group(0)!, true));
      i = m.end;
    }
    if (i < text.length) out.add((text.substring(i), false));
    return out;
  }

  /// هل المقطع معادلة لازم تنرسم قطعة وحدة؟ (المصطلح الإنجليزي مثل (Linear Regression) لا).
  static bool isAtomic(String run) =>
      _hasSpaceOrOp.hasMatch(run) && (_equationLike.hasMatch(run) || !_englishWord.hasMatch(run));

  /// أجزاء المعادلة اللي ممكن كل واحد منها يكون في سطر: المعادلة القصيرة جزء واحد،
  /// والطويلة تنقسم عند «=» أو «≈» برّا الأقواس، والعلامة تبدأ الجزء اللي بعدها.
  static List<String> chunks(String run) {
    if (run.length <= splitAfter) return [run];
    final out = <String>[];
    var depth = 0, start = 0;
    for (var i = 0; i < run.length; i++) {
      final ch = run[i];
      if (ch == '(') depth++;
      if (ch == ')') depth--;
      if (depth == 0 && (ch == '=' || ch == '≈') && i > start && run[i - 1] == ' ') {
        out.add(run.substring(start, i).trimRight());
        start = i;
      }
    }
    out.add(run.substring(start));
    // الطرف القصير (x أو f(8)) ما ينفصل عن اللي بعده.
    while (out.length > 1 && out.first.length < 6) {
      out.replaceRange(0, 2, ['${out[0]} ${out[1]}']);
    }
    return out;
  }

  /// نص المقطع الرياضي كـ spans (الكسور فوق بعض).
  static List<InlineSpan> _mathSpans(String s, TextStyle base) {
    final spans = <InlineSpan>[];
    var j = 0;
    for (final f in _frac.allMatches(s)) {
      if (f.start > j) spans.add(TextSpan(text: s.substring(j, f.start)));
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Fraction(numerator: f.group(1)!, denominator: f.group(2)!, style: base),
      ));
      j = f.end;
    }
    if (j < s.length) spans.add(TextSpan(text: s.substring(j)));
    return spans;
  }

  static bool _isSpace(String c) => c.trim().isEmpty;

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final spans = <InlineSpan>[];
    var pos = 0;
    for (final (s, isMath) in segments(text)) {
      final before = pos > 0 ? text[pos - 1] : ' ';
      pos += s.length;
      final after = pos < text.length ? text[pos] : ' ';
      if (!isMath) {
        spans.add(TextSpan(text: s));
        continue;
      }
      spans.add(const TextSpan(text: _lri));
      if (!isAtomic(s)) {
        spans.addAll(_mathSpans(s, base));
      } else {
        if (!_isSpace(before)) spans.add(const TextSpan(text: _wj));
        final parts = chunks(s);
        for (var k = 0; k < parts.length; k++) {
          if (k > 0) spans.add(const TextSpan(text: ' '));
          spans.add(WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: _FitWidth(
              child: Text.rich(
                TextSpan(children: _mathSpans(parts[k], base)),
                key: const ValueKey('math-unit'),
                style: base,
                textDirection: TextDirection.ltr,
                softWrap: false,
                maxLines: 1,
              ),
            ),
          ));
        }
        if (!_isSpace(after)) spans.add(const TextSpan(text: _wj));
      }
      spans.add(const TextSpan(text: _pdi));
    }
    return Text.rich(TextSpan(children: spans), style: style, textAlign: textAlign, maxLines: maxLines);
  }
}

/// يرسم ابنه بعرضه الطبيعي في سطر واحد، ولو أعرض من المتاح يصغّره بالتناسب
/// (مع الحفاظ على خط القاعدة عشان يمشي مع النص اللي حوله).
class _FitWidth extends SingleChildRenderObjectWidget {
  const _FitWidth({required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFitWidth();
}

class _RenderFitWidth extends RenderProxyBox {
  double _scale = 1;

  static const _free = BoxConstraints();

  (Size, double) _fit(Size child, BoxConstraints c) {
    final s = (child.width > c.maxWidth && child.width > 0) ? c.maxWidth / child.width : 1.0;
    return (c.constrain(Size(child.width * s, child.height * s)), s);
  }

  @override
  void performLayout() {
    child!.layout(_free, parentUsesSize: true);
    final (sz, s) = _fit(child!.size, constraints);
    size = sz;
    _scale = s;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => _fit(child!.getDryLayout(_free), constraints).$1;

  @override
  double? computeDryBaseline(BoxConstraints constraints, TextBaseline baseline) {
    final b = child!.getDryBaseline(_free, baseline);
    return b == null ? null : b * _fit(child!.getDryLayout(_free), constraints).$2;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final b = child!.getDistanceToActualBaseline(baseline);
    return b == null ? null : b * _scale;
  }

  @override
  double computeMinIntrinsicWidth(double height) => child!.getMaxIntrinsicWidth(double.infinity);
  @override
  double computeMaxIntrinsicWidth(double height) => child!.getMaxIntrinsicWidth(double.infinity);
  @override
  double computeMinIntrinsicHeight(double width) => child!.getMinIntrinsicHeight(double.infinity);
  @override
  double computeMaxIntrinsicHeight(double width) => child!.getMaxIntrinsicHeight(double.infinity);

  Matrix4 get _transform => Matrix4.diagonal3Values(_scale, _scale, 1);

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_scale == 1) {
      context.paintChild(child!, offset);
      layer = null;
      return;
    }
    layer = context.pushTransform(needsCompositing, offset, _transform,
        (ctx, o) => ctx.paintChild(child!, o), oldLayer: layer as TransformLayer?);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) => transform.multiply(_transform);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => result.addWithPaintTransform(
      transform: _transform, position: position, hitTest: (r, p) => child!.hitTest(r, position: p));
}

/// كسر فوق بعض: البسط، خط، المقام.
class Fraction extends StatelessWidget {
  const Fraction({super.key, required this.numerator, required this.denominator, required this.style});

  final String numerator;
  final String denominator;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final size = (style.fontSize ?? 16) * 0.78;
    final s = style.copyWith(fontSize: size, height: 1.15, fontWeight: FontWeight.w600);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: size * 0.15),
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(numerator, style: s, textAlign: TextAlign.center, textDirection: TextDirection.ltr),
            Container(height: 1.6, color: style.color, margin: const EdgeInsets.symmetric(vertical: 1)),
            Text(denominator, style: s, textAlign: TextAlign.center, textDirection: TextDirection.ltr),
          ],
        ),
      ),
    );
  }
}
