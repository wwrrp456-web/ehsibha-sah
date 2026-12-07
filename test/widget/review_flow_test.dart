import 'dart:convert';
import 'dart:io';

import 'package:ehsibha_sah/progress/models/progress.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_app.dart';

Map<String, dynamic> _json(String path) => jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

Future<void> _tapChoice(WidgetTester tester, int i) async {
  await tester.ensureVisible(find.byKey(ValueKey('choice-$i')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey('choice-$i')));
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  // أول جلسة لدرس u1l1: سؤال المراجعة الأول ثم التمرين الأول (بالتناوب).
  final life = ((_json('assets/life/unit1.json')['lessons'] as Map<String, dynamic>)['u1l1'] as Map<String, dynamic>);
  final review0 = ((life['review'] as List).first as Map<String, dynamic>)['answer_index'] as int;
  final rule = (life['map'] as Map<String, dynamic>)['rule'] as String;
  final lesson = (_json('assets/content/unit1_numbers.json')['lessons'] as List).cast<Map<String, dynamic>>().first;
  final ex0 = ((lesson['exercises'] as List).first as Map<String, dynamic>)['answer_index'] as int;

  testWidgets('المراجعة اليومية: درس قديم يرجع، الغلط يذكّر بالقاعدة ويقصّر الفاصل، و«خرائطي»', (tester) async {
    final store = InMemoryProgressStore(
      progress: const Progress(
        placement: PlacementResult(startUnit: 1, takenOn: '2026-12-05'),
        completedLessons: {'u1l1': '2026-12-05'},
      ),
    );
    await pumpApp(tester, store); // الساعة 2026-12-06

    expect(find.text('مراجعة اليوم'), findsOneWidget);
    await _tapText(tester, 'ابدأ المراجعة');
    await settle(tester);

    // السؤال 1: غلط ثم صح ← «تذكّر القاعدة» من خريطة الدرس
    final candidates = [0, 1, 2, 3].where((i) => i != review0 && find.byKey(ValueKey('choice-$i')).evaluate().isNotEmpty);
    await _tapChoice(tester, candidates.first);
    await _tapChoice(tester, review0);
    expect(find.text('تذكّر القاعدة'), findsOneWidget);
    expect(find.text(rule), findsOneWidget);
    await _tapText(tester, 'التالي');

    // السؤال 2: صح من أول مرة
    await _tapChoice(tester, ex0);
    expect(find.text('صح عليك!'), findsOneWidget);
    await _tapText(tester, 'خلّص المراجعة');

    expect(find.text('خلّصت مراجعة اليوم!'), findsOneWidget);
    final item = store.progress.reviews['u1l1']!;
    expect(item.stage, 0, reason: 'غلطة وحدة في المرحلة 0 تبقى 0');
    expect(item.due, '2026-12-07');
    expect(item.lapses, 1);
    expect(store.progress.streak.lastActiveDay, '2026-12-06', reason: 'المراجعة تحسب في السلسلة');

    await _tapText(tester, 'تمام');
    expect(find.text('ما عندك مراجعة اليوم'), findsOneWidget);

    await _tapText(tester, 'خرائطي');
    expect(find.text('الفكرة الكبيرة للوحدة'), findsOneWidget);
    await tester.tap(find.text(rule));
    await tester.pumpAndSettle();
    expect(find.text('ليش؟'), findsOneWidget);
    expect(find.text('انتبه'), findsOneWidget);
  });
}
