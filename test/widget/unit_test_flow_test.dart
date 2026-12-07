import 'dart:convert';
import 'dart:io';

import 'package:ehsibha_sah/progress/models/progress.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_app.dart';

/// أسئلة اختبار الوحدة 1 من الملف نفسه.
List<Map<String, dynamic>> unitTest() {
  final unit = jsonDecode(File('assets/content/unit1_numbers.json').readAsStringSync()) as Map<String, dynamic>;
  return (unit['unit_test'] as List<dynamic>).cast<Map<String, dynamic>>();
}

/// كل دروس الوحدة 1 مكتملة.
InMemoryProgressStore unit1Done() => InMemoryProgressStore(
      progress: Progress(
        placement: const PlacementResult(startUnit: 1, takenOn: '2026-12-06', skippedTest: true),
        completedLessons: {for (var i = 1; i <= 8; i++) 'u1l$i': '2026-12-06'},
      ),
    );

/// يجاوب الأسئلة: [correct] = عدد الأسئلة اللي يجاوبها صح من الأول.
Future<void> answerQuiz(WidgetTester tester, int correct) async {
  final qs = unitTest();
  for (var i = 0; i < qs.length; i++) {
    final a = qs[i]['answer_index'] as int;
    final pick = i < correct ? a : (a + 1) % (qs[i]['choices'] as List).length;
    await tester.tap(find.byKey(ValueKey('quiz-choice-$pick')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(i == qs.length - 1 ? 'شوف النتيجة' : 'التالي'));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('الاختبار مقفل لين تخلص الدروس', (tester) async {
    await pumpApp(tester, InMemoryProgressStore());
    await tester.tap(find.text('الدروس').last);
    await tester.pumpAndSettle();
    final station = find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'اختبار الوحدة', skipOffstage: false);
    await tester.ensureVisible(station);
    await tester.pumpAndSettle();
    await tester.tap(station);
    await tester.pump();
    expect(find.text('خلّص كل دروس الوحدة عشان ينفتح الاختبار'), findsOneWidget);
  });

  testWidgets('نجاح 6/8: نتيجة بلون الإنجاز، تنحفظ، والوحدة 2 تنفتح', (tester) async {
    final store = unit1Done();
    await pumpApp(tester, store);
    expect(find.text('ابدأ اختبار الوحدة'), findsOneWidget);
    await tester.tap(find.text('ابدأ اختبار الوحدة'));
    await tester.pumpAndSettle();
    expect(find.text('بدون تلميحات'), findsOneWidget);
    expect(find.text('السؤال 1 من 8'), findsOneWidget);

    // «التالي» معطّل لين يختار، ويقدر يغيّر اختياره.
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'التالي')).onPressed, isNull);

    await answerQuiz(tester, 6);
    expect(find.text('6/8'), findsOneWidget);
    expect(find.text('نجحت!'), findsOneWidget);
    expect(find.text('انفتحت الوحدة 2'), findsOneWidget);
    expect(find.textContaining('راجع: '), findsWidgets);

    final rec = store.progress.unitTests[1]!;
    expect(rec.passed, isTrue);
    expect(rec.lastScore, 6);
    expect(rec.attempts, 1);

    await tester.tap(find.text('يلا للوحدة 2'));
    await settle(tester);
    expect(find.text('خريطة الدروس'), findsOneWidget);
  });

  testWidgets('رسوب 5/8: نقاط الضعف من lesson_id + راجع + عيد الاختبار', (tester) async {
    final store = unit1Done();
    await pumpApp(tester, store);
    await tester.tap(find.text('ابدأ اختبار الوحدة'));
    await tester.pumpAndSettle();
    await answerQuiz(tester, 5);
    expect(find.text('5/8'), findsOneWidget);
    expect(find.text('قرّبت!'), findsOneWidget);
    expect(find.text('نقاط الضعف'), findsOneWidget);

    final qs = unitTest();
    final weak = {for (final q in qs.sublist(5)) q['lesson_id'] as String};
    expect(store.progress.unitTests[1]!.lastWrongLessonIds.toSet(), weak);
    expect(store.progress.unitTests[1]!.passed, isFalse);
    expect(find.text('راجع', skipOffstage: false), findsNWidgets(weak.length));

    await tester.tap(find.text('عيد الاختبار'));
    await tester.pumpAndSettle();
    expect(find.text('السؤال 1 من 8'), findsOneWidget);
  });

  testWidgets('الخروج من الاختبار في النص يسأل وما يحفظ', (tester) async {
    final store = unit1Done();
    await pumpApp(tester, store);
    await tester.tap(find.text('ابدأ اختبار الوحدة'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('quiz-choice-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    expect(find.text('تطلع من الاختبار؟'), findsOneWidget);
    await tester.tap(find.text('اطلع'));
    await tester.pumpAndSettle();
    expect(store.progress.unitTests, isEmpty);
  });
}
