import 'package:ehsibha_sah/features/interactive/number_line.dart';
import 'package:flutter_test/flutter_test.dart';

import '../widget/test_app.dart';
import 'package:ehsibha_sah/progress/models/progress.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';

void main() {
  group('الحساب', () {
    test('الأوضاع حسب الدرس (جدول الرسوم في دليل المحتوى)', () {
      expect(NumberLineMode.forLesson('u1l1'), NumberLineMode.compare);
      expect(NumberLineMode.forLesson('u1l2'), NumberLineMode.move);
      expect(NumberLineMode.forLesson('u2l5'), NumberLineMode.decimal);
      expect(NumberLineMode.forLesson('u3l7'), NumberLineMode.inequality);
    });

    test('المقارنة: -7 < -3 مع السبب', () {
      expect(NumberLineMath.compareSymbol(-7, -3), '<');
      expect(NumberLineMath.compareSymbol(4, -2), '>');
      expect(NumberLineMath.compareSymbol(1, 1), '=');
      expect(NumberLineMath.compareSentence(-3, -7), startsWith('-7 أصغر من -3'));
      expect(NumberLineMath.compareSentence(-3, -7), contains('أبعد عن الصفر'));
    });

    test('الجمع والطرح: 5 - (-3) = 8 ويمشي يمين', () {
      expect(NumberLineMath.moveResult(5, false, -3), 8);
      expect(NumberLineMath.moveEquation(5, false, -3), '5 - (-3) = 8');
      expect(NumberLineMath.moveDelta(false, -3), 3);
      expect(NumberLineMath.moveSentence(false, -3), contains('يمين'));
      expect(NumberLineMath.moveResult(-8, true, 5), -3);
      expect(NumberLineMath.moveSentence(true, -2), contains('يسار'));
      expect(NumberLineMath.moveResult(50, false, 80), -30);
    });

    test('العشري: 0.75 = 75/100', () {
      expect(NumberLineMath.decimalAsHundredths(0.75), '0.75 = 75/100');
      expect(NumberLineMath.decimalAsHundredths(2.5), '2.5 = 250/100');
      expect(NumberLineMath.decimalSentence(0.75), contains('بين 0 و1'));
      expect(NumberLineMath.decimalSentence(2), contains('عدد صحيح'));
      expect(NumberLineMath.fmt(1.10), '1.1');
      expect(NumberLineMath.fmt(-4), '-4');
    });

    test('المتباينة: الدائرة والاتجاه وأمثلة الحل', () {
      expect(NumberLineMath.isClosed(IneqOp.ge), isTrue);
      expect(NumberLineMath.isClosed(IneqOp.gt), isFalse);
      expect(NumberLineMath.goesRight(IneqOp.gt), isTrue);
      expect(NumberLineMath.sampleSolutions(IneqOp.gt, 3), [4, 5, 6]);
      expect(NumberLineMath.sampleSolutions(IneqOp.le, 3), [3, 2, 1]);
      for (final op in IneqOp.values) {
        for (final x in NumberLineMath.sampleSolutions(op, -2)) {
          expect(NumberLineMath.satisfies(x, op, -2), isTrue);
        }
      }
    });
  });

  testWidgets('السحب على الخط يغيّر القيمة والجملة', (tester) async {
    await pumpWidgetInTheme(tester, const NumberLineInteractive(lessonId: 'u1l1'));
    expect(find.text('-7  <  -3'), findsOneWidget);
    final canvas = find.byType(NumberLineCanvas);
    final box = tester.getRect(canvas);
    // اسحب من مكان -7 لأقصى اليمين (10).
    final x7 = box.left + NumberLineCanvas.pad + (3 / 20) * (box.width - 2 * NumberLineCanvas.pad);
    await tester.dragFrom(Offset(x7, box.center.dy), Offset(box.right - x7, 0));
    await tester.pumpAndSettle();
    expect(find.text('10  >  -3'), findsOneWidget);
  });

  testWidgets('الدرس u1l1 يعرض خط الأعداد في بطاقة «جرّب بنفسك»', (tester) async {
    final store = InMemoryProgressStore(progress: const Progress(placement: PlacementResult(startUnit: 1, takenOn: '2026-12-06')));
    await pumpApp(tester, store);
    await tester.tap(find.text('ابدأ درسك'));
    await settle(tester);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
    }
    expect(find.text('جرّب بنفسك'), findsOneWidget);
    expect(find.byType(NumberLineCanvas), findsOneWidget);
  });
}
