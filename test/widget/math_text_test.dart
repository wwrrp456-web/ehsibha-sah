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
    }
  });
}
