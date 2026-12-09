import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:ehsibha_sah/features/tricks/challenge_screen.dart';
import 'package:ehsibha_sah/progress/models/progress.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_app.dart';

Future<void> _tapChoice(WidgetTester tester, int i) async {
  await tester.ensureVisible(find.byKey(ValueKey('choice-$i')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey('choice-$i')));
  await tester.pumpAndSettle();
}

/// نص عادي أو نص MathText (يحط علامات اتجاه حول الأرقام، فنشيلها قبل المقارنة).
Finder _anyText(String text, {bool contains = false}) => find.byWidgetPredicate((w) {
      final String? s = switch (w) {
        Text(:final data?) => data,
        RichText(:final text) => text.toPlainText(includeSemanticsLabels: false),
        _ => null,
      };
      if (s == null) return false;
      final clean = s.replaceAll(RegExp('[\u2066-\u2069]'), '');
      return contains ? clean.contains(text) : clean == text;
    });

Future<void> _tapText(WidgetTester tester, String text) async {
  // القوائم تبني اللي على الشاشة بس: ننزل لين يطلع.
  for (var i = 0; i < 10 && _anyText(text).evaluate().isEmpty; i++) {
    await tester.drag(find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last,
        const Offset(0, -300));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(_anyText(text).last);
  await tester.pumpAndSettle();
  await tester.tap(_anyText(text).last);
  await tester.pumpAndSettle();
}

void main() {
  final json = jsonDecode(File('assets/tricks/tricks.json').readAsStringSync()) as Map<String, dynamic>;
  final tricks = (json['tricks'] as List).cast<Map<String, dynamic>>();
  List<int> answersOf(int i) => [
        for (final q in (tricks[i]['questions'] as List).cast<Map<String, dynamic>>()) q['answer_index'] as int,
      ];

  const started = Progress(placement: PlacementResult(startUnit: 1, takenOn: '2026-12-05'));

  testWidgets('من تبويب الدروس: صندوق الحيل ← حيلة جدول 5 كاملة ← الجدول يتلوّن ويُحفظ', (tester) async {
    final store = InMemoryProgressStore(progress: started);
    await pumpApp(tester, store);

    await tester.tap(find.text('الدروس').last);
    await settle(tester);
    // البطاقة تحت طريق الدروس (القائمة تبني اللي على الشاشة بس، فننزل لها).
    final banner = find.text('حيل سهلة تحفظ فيها جدول الضرب والقسمة');
    await tester.scrollUntilVisible(banner, 400,
        scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first);
    // شريط التبويبات فوق آخر القائمة: ننزل لآخرها.
    await tester.drag(find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first,
        const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(banner);
    await settle(tester);

    expect(find.text('حيل سهلة لجدول الضرب والقسمة'), findsOneWidget);
    expect(find.text('خلّصت 0 من 12'), findsOneWidget);
    expect(find.text('باقي لك 100 حقيقة تحفظها.'), findsOneWidget);

    // الحيلة الرابعة: جدول 5
    await _tapText(tester, 'جدول 5: نص جدول 10');
    expect(find.text('معيار يشرح: ليش تشتغل؟'), findsOneWidget);
    await _tapText(tester, 'وريني مثال');
    expect(find.text('انتبه'), findsOneWidget);
    await _tapText(tester, 'جرّب بنفسك');

    final answers = answersOf(3);
    // السؤال الأول: غلط ← تلميح من معيار، ثم صح
    final wrong = [0, 1, 2, 3].firstWhere((i) => i != answers[0]);
    await _tapChoice(tester, wrong);
    expect(find.text('تلميح من معيار'), findsOneWidget);
    await _tapChoice(tester, answers[0]);
    await _tapText(tester, 'السؤال الجاي');
    await _tapChoice(tester, answers[1]);
    expect(find.text('صح عليك!'), findsOneWidget);
    await _tapText(tester, 'السؤال الجاي');
    await _tapChoice(tester, answers[2]);
    await _tapText(tester, 'خلّصت!');
    await settle(tester);

    expect(find.text('حيلة جديدة في صندوقك!'), findsOneWidget);
    expect(find.textContaining('19 خانة جديدة'), findsOneWidget);
    expect(store.loadProgress().tricksDone.keys, ['t4']);
    expect(store.loadProgress().streak.current, 1);

    await _tapText(tester, 'ارجع للصندوق');
    await settle(tester);
    await tester.drag(find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last,
        const Offset(0, 3000));
    await tester.pumpAndSettle();
    expect(find.text('خلّصت 1 من 12'), findsOneWidget);
    expect(find.text('باقي لك 81 حقيقة تحفظها.'), findsOneWidget);
  });

  testWidgets('التحدي السريع: 10 أسئلة، النتيجة تنحفظ كأحسن نتيجة', (tester) async {
    final store = InMemoryProgressStore(progress: started);
    await pumpApp(tester, store,
        home: const ChallengeScreen(), overrides: [challengeRandomProvider.overrideWithValue(() => math.Random(7))]);

    for (var i = 0; i < 10; i++) {
      expect(find.text('سؤال ${i + 1} من 10'), findsOneWidget);
      // نختار أول خيار دايماً: النتيجة تعتمد على البذرة، والمهم إنها تنحسب وتنحفظ.
      await _tapChoice(tester, 0);
      await _tapText(tester, i == 9 ? 'شوف نتيجتك' : 'التالي');
    }
    await settle(tester);
    final best = store.loadProgress().trickChallengeBest;
    expect(best, isNotNull);
    expect(find.text('$best / 10'), findsOneWidget);
  });
}
