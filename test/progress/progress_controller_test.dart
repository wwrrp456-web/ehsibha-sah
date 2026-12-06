import 'package:ehsibha_sah/content/content_repository.dart';
import 'package:ehsibha_sah/progress/progress_controller.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:ehsibha_sah/progress/progression_rules.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ContentLibrary lib;
  setUpAll(() async => lib = await ContentRepository(rootBundle).load());

  late InMemoryProgressStore store;
  late DateTime now;
  late ProviderContainer c;

  setUp(() {
    store = InMemoryProgressStore();
    now = DateTime(2026, 12, 6, 18);
    c = ProviderContainer(overrides: [
      progressStoreProvider.overrideWithValue(store),
      clockProvider.overrideWithValue(() => now),
    ]);
  });
  tearDown(() => c.dispose());

  ProgressController ctrl() => c.read(progressProvider.notifier);

  test('إكمال درس: يتحفظ، ويحدّث السلسلة', () async {
    await ctrl().completeLesson('u1l1');
    expect(store.progress.isLessonCompleted('u1l1'), isTrue);
    expect(store.progress.completedLessons['u1l1'], '2026-12-06');
    expect(c.read(progressProvider).streak.current, 1);

    now = DateTime(2026, 12, 7, 9);
    await ctrl().completeLesson('u1l2');
    expect(c.read(progressProvider).streak.current, 2);
  });

  test('إكمال درس مرتين ما يغيّر تاريخه', () async {
    await ctrl().completeLesson('u1l1');
    now = DateTime(2026, 12, 9);
    await ctrl().completeLesson('u1l1');
    expect(store.progress.completedLessons['u1l1'], '2026-12-06');
  });

  test('أخطاء التمارين تنعدّ لكل درس', () async {
    await ctrl().recordExerciseMistake('u1l3');
    await ctrl().recordExerciseMistake('u1l3');
    expect(store.progress.exerciseMistakes['u1l3'], 2);
  });

  test('اختبار الوحدة: رسوب ثم نجاح، وأفضل درجة تبقى', () async {
    final unit = lib.unit(1)!;
    final right = <int?>[for (final q in unit.unitTest) q.answerIndex];
    final fail = <int?>[...right]
      ..[0] = null
      ..[1] = null
      ..[2] = null; // 5/8
    var r = await ctrl().recordUnitTest(unit, fail);
    expect(r.passed, isFalse);
    expect(r.lastScore, 5);
    expect(r.lastWrongLessonIds, isNotEmpty);

    r = await ctrl().recordUnitTest(unit, right);
    expect(r.passed, isTrue);
    expect(r.attempts, 2);
    expect(r.bestScore, 8);

    r = await ctrl().recordUnitTest(unit, fail);
    expect(r.passed, isTrue, reason: 'النجاح مرة يكفي لفتح الوحدة التالية');
    expect(r.bestScore, 8);
  });

  test('تحديد المستوى يحدد البداية، والقواعد تقرأ التقدّم الجديد', () async {
    c.listen(contentProvider, (_, _) {});
    c.read(contentRepositoryProvider); // نفس rootBundle
    await c.read(contentProvider.future);
    expect(c.read(rulesProvider)!.nextStep(), isA<PlacementStep>());

    await ctrl().skipPlacement();
    expect(store.progress.placement!.skippedTest, isTrue);
    final step = c.read(rulesProvider)!.nextStep();
    expect((step as LessonStep).lesson.id, 'u1l1');

    await ctrl().completeLesson('u1l1');
    expect((c.read(rulesProvider)!.nextStep() as LessonStep).lesson.id, 'u1l2');
  });

  test('الإعدادات تنحفظ', () async {
    await c.read(settingsProvider.notifier).update((s) => s.copyWith(soundEnabled: false));
    expect(store.settings.soundEnabled, isFalse);
    expect(c.read(settingsProvider).soundEnabled, isFalse);
  });
}
