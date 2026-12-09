import 'package:ehsibha_sah/content/content_repository.dart';
import 'package:ehsibha_sah/progress/models/progress.dart';
import 'package:ehsibha_sah/progress/progression_rules.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ContentLibrary lib;
  setUpAll(() async => lib = await ContentRepository(rootBundle).load());

  ProgressionRules rules(Progress p) => ProgressionRules(lib, p);
  const placed = PlacementResult(startUnit: 1, takenOn: '2026-12-06');
  Progress withLessons(Iterable<String> ids, {PlacementResult placement = placed, Map<int, UnitTestRecord>? tests}) =>
      Progress(
        completedLessons: {for (final id in ids) id: '2026-12-06'},
        placement: placement,
        unitTests: tests ?? const {},
      );
  UnitTestRecord passedRecord() =>
      const UnitTestRecord(attempts: 1, bestScore: 7, lastScore: 7, total: 8, passed: true, lastWrongLessonIds: []);
  List<String> unitLessonIds(int unitId) => lib.unit(unitId)!.lessons.map((l) => l.id).toList();

  group('متعلّم جديد', () {
    test('الخطوة الأولى اختبار تحديد المستوى', () {
      expect(rules(Progress.empty).nextStep(), isA<PlacementStep>());
    });

    test('الوحدة 1 الدرس 1 حالي، وكل الباقي مقفل', () {
      final r = rules(withLessons([]));
      expect(r.lessonStatus('u1l1'), LessonStatus.current);
      expect(r.lessonStatus('u1l2'), LessonStatus.locked);
      expect(r.unitStatus(1), UnitStatus.inProgress);
      for (var u = 2; u <= 6; u++) {
        expect(r.unitStatus(u), UnitStatus.locked);
      }
      expect(r.lessonStatus('u2l1'), LessonStatus.locked);
      expect(r.isUnitTestUnlocked(1), isFalse);
      expect((r.nextStep() as LessonStep).lesson.id, 'u1l1');
    });
  });

  group('ترتيب الوحدة 1 (القوى والجذور قبل ترتيب العمليات)', () {
    test('بعد u1l3 يجي درس القوى u1l5', () {
      final r = rules(withLessons(['u1l1', 'u1l2', 'u1l3']));
      expect((r.nextStep() as LessonStep).lesson.id, 'u1l5');
      expect(r.lessonStatus('u1l4'), LessonStatus.locked);
    });

    test('تقدّم محفوظ بالترتيب القديم (خلّص 1-4) ما يضيع وما يفتح درس متقدّم', () {
      final r = rules(withLessons(['u1l1', 'u1l2', 'u1l3', 'u1l4']));
      expect(r.lessonStatus('u1l4'), LessonStatus.completed);
      expect(r.lessonStatus('u1l5'), LessonStatus.current);
      expect(r.lessonStatus('u1l6'), LessonStatus.locked);
      expect(r.lessonStatus('u1l7'), LessonStatus.locked);
      expect(r.completedCountIn(lib.unit(1)!), 4);
      final r2 = rules(withLessons(['u1l1', 'u1l2', 'u1l3', 'u1l4', 'u1l5', 'u1l6']));
      expect((r2.nextStep() as LessonStep).lesson.id, 'u1l7');
    });
  });

  test('بعد إكمال u1l1: مكتمل، وu1l2 حالي', () {
    final r = rules(withLessons(['u1l1']));
    expect(r.lessonStatus('u1l1'), LessonStatus.completed);
    expect(r.lessonStatus('u1l2'), LessonStatus.current);
    expect(r.lessonStatus('u1l3'), LessonStatus.locked);
  });

  test('اختبار الوحدة يُفتح بعد كل دروسها فقط', () {
    final ids = unitLessonIds(1);
    expect(rules(withLessons(ids.take(ids.length - 1))).isUnitTestUnlocked(1), isFalse);
    final r = rules(withLessons(ids));
    expect(r.isUnitTestUnlocked(1), isTrue);
    expect(r.nextStep(), isA<UnitTestStep>());
    expect(r.unitStatus(2), UnitStatus.locked, reason: 'الوحدة 2 تنتظر النجاح في الاختبار');
  });

  test('النجاح في اختبار الوحدة يفتح اللي بعدها', () {
    final r = rules(withLessons(unitLessonIds(1), tests: {1: passedRecord()}));
    expect(r.unitStatus(1), UnitStatus.passed);
    expect(r.unitStatus(2), UnitStatus.inProgress);
    expect(r.lessonStatus('u2l1'), LessonStatus.current);
    expect((r.nextStep() as LessonStep).lesson.id, 'u2l1');
  });

  group('درجة النجاح 6/8 (75%)', () {
    test('passMark', () {
      expect(ProgressionRules.passMark(8), 6);
      expect(ProgressionRules.isPassingScore(6, 8), isTrue);
      expect(ProgressionRules.isPassingScore(5, 8), isFalse);
    });

    test('نقاط الضعف من lesson_id للأسئلة الخاطئة، بدون تكرار', () {
      final unit = lib.unit(1)!;
      final allRight = <int?>[for (final q in unit.unitTest) q.answerIndex];
      expect(ProgressionRules.scoreOf(unit.unitTest, allRight), 8);
      expect(ProgressionRules.weakLessons(unit, allRight), isEmpty);

      final twoWrong = <int?>[...allRight];
      twoWrong[0] = (twoWrong[0]! + 1) % unit.unitTest[0].choices.length;
      twoWrong[1] = null; // ما جاوب
      expect(ProgressionRules.scoreOf(unit.unitTest, twoWrong), 6);
      final weak = ProgressionRules.weakLessons(unit, twoWrong);
      expect(weak.toSet(), {unit.unitTest[0].lessonId, unit.unitTest[1].lessonId});
    });
  });

  test('التمارين: التلميح بعد أول خطأ، والجواب بعد الثاني', () {
    expect(ProgressionRules.feedbackAfterWrong(1), ExerciseFeedback.showHint);
    expect(ProgressionRules.feedbackAfterWrong(2), ExerciseFeedback.revealAnswer);
    expect(ProgressionRules.feedbackAfterWrong(3), ExerciseFeedback.revealAnswer);
  });

  group('اختبار تحديد المستوى (scoring_rule)', () {
    List<int?> allCorrect() => [for (final q in lib.placementTest.questions) q.answerIndex];

    test('أول وحدة فيها خطأ هي البداية', () {
      final answers = allCorrect();
      final firstUnit3 = lib.placementTest.questions.indexWhere((q) => q.unitId == 3);
      answers[firstUnit3 + 1] = (answers[firstUnit3 + 1]! + 1) % 4;
      expect(ProgressionRules.placementStartUnit(lib.placementTest, answers), 3);
    });

    test('«ما أعرف» = خطأ', () {
      final answers = allCorrect();
      answers[0] = null;
      expect(ProgressionRules.placementStartUnit(lib.placementTest, answers), 1);
    });

    test('الكل صح: يبدأ من الوحدة 6', () {
      expect(ProgressionRules.placementStartUnit(lib.placementTest, allCorrect()), 6);
    });

    test('الوحدات قبل البداية متجاوزة ومفتوحة كلها', () {
      final r = rules(withLessons([], placement: const PlacementResult(startUnit: 3, takenOn: '2026-12-06')));
      expect(r.unitStatus(1), UnitStatus.skipped);
      expect(r.unitStatus(2), UnitStatus.skipped);
      expect(r.unitStatus(3), UnitStatus.inProgress);
      expect(r.unitStatus(4), UnitStatus.locked);
      expect(r.lessonStatus('u1l5'), isNot(LessonStatus.locked));
      expect(r.isUnitTestUnlocked(2), isTrue);
      expect((r.nextStep() as LessonStep).lesson.id, 'u3l1');
    });
  });

  test('كل الوحدات مجتازة: خلّص كل شي', () {
    final all = lib.allLessons.map((l) => l.id);
    final r = rules(withLessons(all, tests: {for (var u = 1; u <= 6; u++) u: passedRecord()}));
    expect(r.nextStep(), isA<AllDoneStep>());
  });

  test('id درس مو موجود في المحتوى يُتجاهل بدون خطأ', () {
    final r = rules(withLessons(['u9l9', 'u1l1']));
    expect(r.lessonStatus('u9l9'), LessonStatus.locked);
    expect(r.lessonStatus('u1l2'), LessonStatus.current);
  });
}
