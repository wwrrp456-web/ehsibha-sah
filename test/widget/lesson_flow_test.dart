import 'dart:convert';
import 'dart:io';

import 'package:ehsibha_sah/core/theme/app_tokens.dart';
import 'package:ehsibha_sah/progress/models/progress.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_app.dart';

/// الأجوبة الصحيحة من ملف المحتوى نفسه (u1l1).
List<int> answersFor(String lessonId) {
  final unit = jsonDecode(File('assets/content/unit1_numbers.json').readAsStringSync()) as Map<String, dynamic>;
  final lesson = (unit['lessons'] as List<dynamic>).cast<Map<String, dynamic>>().firstWhere((l) => l['id'] == lessonId);
  return [for (final e in (lesson['exercises'] as List<dynamic>).cast<Map<String, dynamic>>()) e['answer_index'] as int];
}

/// أجوبة «من حياتك» من ملف الإضافات نفسه.
List<int> lifeAnswersFor(String lessonId) {
  final unit = jsonDecode(File('assets/life/unit${lessonId[1]}.json').readAsStringSync()) as Map<String, dynamic>;
  final life = ((unit['lessons'] as Map<String, dynamic>)[lessonId] as Map<String, dynamic>)['life'] as Map<String, dynamic>;
  return [for (final q in (life['questions'] as List<dynamic>).cast<Map<String, dynamic>>()) q['answer_index'] as int];
}

Future<void> tapChoice(WidgetTester tester, int i) async {
  await tester.ensureVisible(find.byKey(ValueKey('choice-$i')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey('choice-$i')));
  await tester.pumpAndSettle();
}

Future<void> goThroughCards(WidgetTester tester) async {
  for (var i = 0; i < 10 && find.text('يلا نتمرّن').evaluate().isEmpty; i++) {
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
  }
  expect(find.text('جاهز تتمرّن؟'), findsOneWidget);
}

void main() {
  final answers = answersFor('u1l1');

  testWidgets('درس كامل: البطاقات ← التمارين (تلميح بعد الخطأ) ← الإكمال والحفظ', (tester) async {
    final store = InMemoryProgressStore();
    await pumpApp(tester, store);

    await tester.tap(find.text('ابدأ أول درس'));
    await settle(tester);
    expect(find.text('الأعداد الصحيحة وخط الأعداد'), findsOneWidget);
    expect(find.text('من الحياة'), findsOneWidget);
    expect(store.progress.placement?.skippedTest, isTrue, reason: 'أول درس بدون تحديد مستوى = من الوحدة 1');

    await goThroughCards(tester);
    await tester.tap(find.text('يلا نتمرّن'));
    await settle(tester);
    expect(find.text('التمرين 1 من 3'), findsOneWidget);

    // التمرين 1: خطأ ثم صح
    final wrong = (answers[0] + 1) % 4;
    await tapChoice(tester, wrong);
    expect(find.text('تلميح من معيار'), findsOneWidget);
    expect(store.progress.exerciseMistakes['u1l1'], 1);
    await tapChoice(tester, answers[0]);
    expect(find.text('صح عليك!'), findsOneWidget);
    expect(find.text('وصلت لها. هذا هو التعلّم.'), findsOneWidget);
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();

    // التمرين 2: صح من أول مرة
    await tapChoice(tester, answers[1]);
    expect(find.text('من أول محاولة. كمّل كذا.'), findsOneWidget);
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();

    // التمرين 3: صح ← خلّص الدرس
    await tapChoice(tester, answers[2]);
    await tester.tap(find.text('خلّص الدرس'));
    await settle(tester);

    // «من حياتك»: موقف واقعي بخطوتين، الأولى بغلطة ← تلميح.
    expect(store.progress.isLessonCompleted('u1l1'), isTrue);
    expect(store.progress.reviews['u1l1']?.due, '2026-12-07', reason: 'يرجع للمراجعة بكرة');
    expect(find.text('من حياتك'), findsWidgets);
    final life = lifeAnswersFor('u1l1');
    await tester.tap(find.text('يلا نحلّه'));
    await tester.pumpAndSettle();
    expect(find.text('الخطوة 1 من 2'), findsOneWidget);
    await tapChoice(tester, (life[0] + 1) % 3);
    expect(find.text('تلميح من معيار'), findsOneWidget);
    await tapChoice(tester, life[0]);
    await tester.ensureVisible(find.text('الخطوة الجاية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الخطوة الجاية'));
    await tester.pumpAndSettle();
    await tapChoice(tester, life[1]);
    expect(find.text('صح عليك!'), findsOneWidget);
    await tester.ensureVisible(find.text('وش طلع معنا؟'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('وش طلع معنا؟'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('شوف خريطة الدرس'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('شوف خريطة الدرس'));
    await settle(tester);

    expect(find.text('خلّصت الدرس!'), findsOneWidget);
    expect(find.text('خريطة الدرس'), findsOneWidget);
    expect(store.progress.streak.current, 1);

    // «ارجع للخريطة»: u1l1 مكتمل و u1l2 الحالي
    await tester.tap(find.text('ارجع للخريطة'));
    await settle(tester);
    expect(find.text('خريطة الدروس'), findsOneWidget);
    expect(find.text('ابدأ من هنا'), findsOneWidget);
    expect(find.bySemanticsLabel('الأعداد الصحيحة وخط الأعداد، مكتمل'), findsOneWidget);
  });

  testWidgets('خطأين: يظهر الجواب الصحيح، والتمرين يرجع في الآخر', (tester) async {
    final store = InMemoryProgressStore(
      progress: const Progress(placement: PlacementResult(startUnit: 1, takenOn: '2026-12-06')),
    );
    await pumpApp(tester, store);
    await tester.tap(find.text('ابدأ درسك'));
    await settle(tester);
    await goThroughCards(tester);
    await tester.tap(find.text('يلا نتمرّن'));
    await settle(tester);

    final w1 = (answers[0] + 1) % 4, w2 = (answers[0] + 2) % 4;
    await tapChoice(tester, w1);
    await tapChoice(tester, w2);
    expect(find.textContaining('الجواب الصحيح'), findsOneWidget);
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();

    await tapChoice(tester, answers[1]);
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    await tapChoice(tester, answers[2]);
    // التمرين الأول باقي، فالزر «التالي» مو «خلّص الدرس»
    expect(find.text('خلّص الدرس'), findsNothing);
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(find.textContaining('رجعنا لهذا التمرين'), findsOneWidget);
    expect(store.progress.isLessonCompleted('u1l1'), isFalse);

    await tapChoice(tester, answers[0]);
    await tester.tap(find.text('خلّص الدرس'));
    await settle(tester);
    expect(store.progress.isLessonCompleted('u1l1'), isTrue);
    // «تخطّى» في «من حياتك» يروح للإكمال مباشرة.
    await tester.tap(find.text('تخطّى'));
    await settle(tester);
    expect(find.text('خلّصت الدرس!'), findsOneWidget);
  });

  testWidgets('الخريطة: الدرس المقفل يعطي رسالة وما ينفتح', (tester) async {
    await pumpApp(tester, InMemoryProgressStore());
    await tester.tap(find.text('الدروس').last);
    await tester.pumpAndSettle();
    expect(find.text('ابدأ من هنا'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('، مقفل')).first);
    await tester.pump();
    expect(find.text('مقفل: خلّص اللي قبله أول'), findsOneWidget);
    // الوحدة 2 مقفلة
    await tester.tap(find.text('الكسور والنسب'));
    await tester.pump();
    expect(find.text('مقفل: خلّص اللي قبله أول'), findsWidgets);
  });

  testWidgets('حجم الخط 1.3: شاشة الدرس بدون overflow', (tester) async {
    final store = InMemoryProgressStore(
      progress: const Progress(placement: PlacementResult(startUnit: 1, takenOn: '2026-12-06')),
    );
    store.settings = store.settings.copyWith(lessonTextScale: LessonTextScale.xlarge);
    await pumpApp(tester, store);
    await tester.tap(find.text('ابدأ درسك'));
    await settle(tester);
    await goThroughCards(tester);
    expect(tester.takeException(), isNull);
  });
}
