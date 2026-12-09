import 'dart:convert';
import 'dart:io';

import 'package:ehsibha_sah/core/widgets/math_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  List<String> mathRuns(String s) => [for (final (t, m) in MathText.segments(s)) if (m) t];

  test('المقاطع الرياضية تنعزل عن العربي', () {
    expect(mathRuns('-6 + 10 = ؟'), ['-6 + 10 = ؟']);
    expect(mathRuns('أيهما أكبر: -3 أو -7؟'), ['-3', '-7']);
    expect(mathRuns('حل: 4x - 6 = 18'), ['4x - 6 = 18']);
    expect(mathRuns('القيمة المطلقة |-5| = 5.'), ['|-5| = 5']);
    expect(mathRuns('f(x) = 2x + 1 تعني'), ['f(x) = 2x + 1']);
    expect(mathRuns('كم 2⁶؟'), ['2⁶']);
    expect(mathRuns('3(n - 2)'), ['3(n - 2)']);
    expect(mathRuns('سعة التخزين (1 كيلوبايت = 2¹⁰ بايت)'), ['1', '2¹⁰']);
    expect(mathRuns('المعادلة (Equation)'), ['(Equation)']);
    expect(mathRuns('بدون أرقام'), isEmpty);
    // معادلات كانت تتقطّع لأجزاء (وتنقلب أو تنكسر على سطرين).
    expect(mathRuns('الضرب: (a/b) × (c/d) = (a×c)/(b×d).'), ['(a/b) × (c/d) = (a×c)/(b×d)']);
    expect(mathRuns('المسافة: (x₂ - x₁)² + (y₂ - y₁)²'), ['(x₂ - x₁)² + (y₂ - y₁)²']);
    expect(mathRuns('المسافة = √((x₂ - x₁)² + (y₂ - y₁)²).'), ['√((x₂ - x₁)² + (y₂ - y₁)²)']);
    expect(mathRuns('الوتر c = √(a² + b²) دائماً'), ['c = √(a² + b²)']);
    expect(mathRuns('x = 500 ÷ 30 ≈ 16.7 يوم'), ['x = 500 ÷ 30 ≈ 16.7']);
    expect(mathRuns('المحيط = 2 × π × r.'), ['2 × π × r']);
    expect(mathRuns('4! = 4 × 3 × 2 × 1.'), ['4! = 4 × 3 × 2 × 1']);
    expect(mathRuns('t = 450 / 90 = 5 ساعات'), ['t = 450 / 90 = 5']);
    expect(mathRuns('-2 × (-5) = +10'), ['-2 × (-5) = +10']);
    // السهم في الجملة العربية يبقى فاصل (اتجاهه عربي).
    expect(mathRuns('750 ← 7.50.'), ['750', '7.50']);
  });

  test('المعادلة قطعة وحدة، والمصطلح الإنجليزي لا', () {
    expect(MathText.isAtomic('4x - 6 = 18'), isTrue);
    expect(MathText.isAtomic('(x, y)'), isTrue);
    expect(MathText.isAtomic('(Linear Regression)'), isFalse);
    expect(MathText.isAtomic('x²'), isFalse);
  });

  test('المعادلة الطويلة تنقسم بس عند = وبرّا الأقواس', () {
    expect(MathText.chunks('3x + 5 = 20'), ['3x + 5 = 20']);
    expect(MathText.chunks('(200 - 80) ÷ (5 - 2) = 120 ÷ 3 = 40'), ['(200 - 80) ÷ (5 - 2)', '= 120 ÷ 3', '= 40']);
    expect(MathText.chunks('x = (y₂ - y₁) / (x₂ - x₁)'), ['x = (y₂ - y₁) / (x₂ - x₁)']);
    expect(MathText.chunks('f(8) = 3 × 8 + 15 = 24 + 15'), ['f(8) = 3 × 8 + 15', '= 24 + 15']);
  });

  testWidgets('الكسر يُرسم فوق بعض', (tester) async {
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.rtl,
      child: Center(child: MathText('1/4 + 1/6 = ؟')),
    ));
    expect(find.byType(Fraction), findsNWidgets(2));
    final f = tester.widget<Fraction>(find.byType(Fraction).first);
    expect((f.numerator, f.denominator), ('1', '4'));
  });

  test('كل نصوص المحتوى تتقسّم وترجع نفسها بدون فقد', () {
    final strings = <String>[];
    void walk(Object? v) {
      if (v is String) strings.add(v);
      if (v is List) v.forEach(walk);
      if (v is Map) v.values.forEach(walk);
    }
    for (final f in Directory('assets/content').listSync().whereType<File>().where((f) => f.path.endsWith('.json'))) {
      walk(jsonDecode(f.readAsStringSync()));
    }
    expect(strings.length, greaterThan(1000));
    for (final s in strings) {
      expect(MathText.segments(s).map((e) => e.$1).join(), s);
      for (final (run, m) in MathText.segments(s)) {
        if (m) expect(MathText.chunks(run).join(' ').replaceAll('  ', ' '), run);
      }
    }
  });

  testWidgets('كل معادلات المحتوى ما تنكسر على شاشة جوال ضيقة (320)', (tester) async {
    final strings = <String>[];
    void walk(Object? v) {
      if (v is String) strings.add(v);
      if (v is List) v.forEach(walk);
      if (v is Map) v.values.forEach(walk);
    }
    for (final f in Directory('assets/content').listSync().whereType<File>().where((f) => f.path.endsWith('.json'))) {
      walk(jsonDecode(f.readAsStringSync()));
    }
    // عرض نص بطاقة على جوال 320dp ناقص الحواف، وبخط كبير.
    const width = 320.0 - 2 * 24;
    var units = 0;
    var minScale = 1.0;
    final withMath = strings.where((s) => MathText.segments(s).any((e) => e.$2 && MathText.isAtomic(e.$1))).toList();
    for (var i = 0; i < withMath.length; i += 40) {
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.rtl,
        child: SingleChildScrollView(
          child: Center(
            child: SizedBox(
              width: width,
              child: Column(children: [
                for (final s in withMath.skip(i).take(40))
                  MathText(s, style: const TextStyle(fontFamily: 'ReadexPro', fontSize: 30, height: 1.6)),
              ]),
            ),
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
      for (final e in find.byKey(const ValueKey('math-unit')).evaluate()) {
        final box = e.renderObject! as RenderBox;
        units++;
        // ابن القطعة سطر واحد دائماً، ولو أعرض من السطر يصغر بدل ما ينكسر.
        final shown = box.localToGlobal(Offset(box.size.width, 0)).dx - box.localToGlobal(Offset.zero).dx;
        expect(shown, lessThanOrEqualTo(width + 0.5));
        final scale = shown / box.size.width;
        if (scale < minScale) minScale = scale;
      }
    }
    expect(units, greaterThan(300));
    // أطول جزء ما يصغر لدرجة ما يتقرأ.
    expect(minScale, greaterThan(0.75));
  });
}
