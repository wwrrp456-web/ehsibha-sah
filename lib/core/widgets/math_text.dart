import 'package:material_ui/material_ui.dart';

/// نص عربي فيه أرقام ومعادلات: المعادلات تُعرض LTR داخل النص (الدستور III)،
/// والكسور مثل 1/4 تُعرض فوق بعض (قرار تصميم المرحلة 0).
///
/// نفس منطق النموذج المعتمد (design/screens/src/screens.src.js: RUN و frac):
/// أي «مقطع رياضي» (أعداد ومتغيرات وعمليات) يُعزل LTR بـ U+2066…U+2069.
class MathText extends StatelessWidget {
  const MathText(this.text, {super.key, this.style, this.textAlign, this.maxLines});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;

  // «ذرّة» رياضية: عدد أو متغير مع أس أو كسر (-3، 2.5، 1/4، x²، f(x)، |−5|، 30%، 90°)،
  // أو قوسين ما فيهم عربي مثل (n - 2). القوس اللي فيه عربي يبقى للنص العربي.
  static const _sup = '⁰¹²³⁴⁵⁶⁷⁸⁹ⁿˣ';
  static const _paren = r'\([^()\u0600-\u06FF]*\)';
  static const _num = '\\|?[-−√]?(?:\\d+(?:[.,]\\d+)*|[a-zA-Z])[a-zA-Z0-9$_sup]*(?:$_paren)?(?:\\/\\d+)?[$_sup%°]?\\|?|$_paren';
  static final run = RegExp('(?:$_num)(?:\\s*[-+×÷=<>≤≥]\\s*(?:؟|$_num))*');
  static final _frac = RegExp(r'(\d+)\/(\d+)');

  static const _lri = '\u2066';
  static const _pdi = '\u2069';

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

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final spans = <InlineSpan>[];
    for (final (s, isMath) in segments(text)) {
      if (!isMath) {
        spans.add(TextSpan(text: s));
        continue;
      }
      spans.add(const TextSpan(text: _lri));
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
      spans.add(const TextSpan(text: _pdi));
    }
    return Text.rich(TextSpan(children: spans), style: style, textAlign: textAlign, maxLines: maxLines);
  }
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
