// قواعد التقدّم من assets/content/README.md («قواعد التقدّم») وقرارات تصميم
// المرحلة 0 (design/screens/README.md). دوال نقية: نفس المدخلات ← نفس النتيجة،
// وما تلمس التخزين. الشاشات تسأل هنا بدل ما تكتب المنطق بنفسها.
import 'package:flutter/foundation.dart';

import '../content/content_repository.dart';
import 'models/progress.dart';

/// حالة محطة الدرس في الخريطة.
enum LessonStatus { completed, current, unlocked, locked }

/// حالة الوحدة.
enum UnitStatus {
  /// ما انفتحت بعد (لازم ينجح في اختبار الوحدة اللي قبلها).
  locked,

  /// تجاوزها باختبار تحديد المستوى: مفتوحة كلها ويقدر يرجع لها أي وقت.
  skipped,

  /// مفتوحة وما نجح في اختبارها بعد.
  inProgress,

  /// نجح في اختبارها.
  passed,
}

/// وش يسوّي المتعلّم بعد خطأ في تمرين.
enum ExerciseFeedback {
  /// أول خطأ: يظهر التلميح (`hint`).
  showHint,

  /// ثاني خطأ (أو أكثر): يظهر الجواب الصحيح بالفيروزي، بدون عنبري.
  revealAnswer,
}

/// الخطوة الجاية للمتعلّم (زر «كمّل درسك» في الرئيسية).
@immutable
sealed class NextStep {
  const NextStep();
}

class PlacementStep extends NextStep {
  const PlacementStep();
}

class LessonStep extends NextStep {
  const LessonStep(this.lesson);
  final Lesson lesson;
}

class UnitTestStep extends NextStep {
  const UnitTestStep(this.unit);
  final Unit unit;
}

class AllDoneStep extends NextStep {
  const AllDoneStep();
}

class ProgressionRules {
  const ProgressionRules(this.content, this.progress);

  final ContentLibrary content;
  final Progress progress;

  /// نسبة النجاح في اختبار الوحدة: 75% (يعني 6 من 8).
  static const passRatio = 0.75;

  /// عدد التمارين اللي لازم تنحل صح عشان يكتمل الدرس.
  static int requiredCorrect(Lesson lesson) => lesson.exercises.length;

  static int passMark(int total) => (total * passRatio).ceil();
  static bool isPassingScore(int score, int total) => score >= passMark(total);

  static ExerciseFeedback feedbackAfterWrong(int wrongAttempts) =>
      wrongAttempts <= 1 ? ExerciseFeedback.showHint : ExerciseFeedback.revealAnswer;

  // ---------- الوحدات ----------

  UnitStatus unitStatus(int unitId) {
    if (progress.isUnitTestPassed(unitId)) return UnitStatus.passed;
    final start = progress.placement?.startUnit ?? 1;
    if (unitId < start) return UnitStatus.skipped;
    if (unitId == content.units.first.unitId || unitId == start) return UnitStatus.inProgress;
    final prev = unitId - 1;
    final prevOk = progress.isUnitTestPassed(prev) || prev < start;
    return prevOk ? UnitStatus.inProgress : UnitStatus.locked;
  }

  bool isUnitUnlocked(int unitId) => unitStatus(unitId) != UnitStatus.locked;

  // ---------- الدروس ----------

  /// داخل الوحدة الدروس بالترتيب: الدرس مفتوح إذا كل اللي قبله مكتمل.
  /// (كل اللي قبله، مو بس الدرس السابق: لو تغيّر ترتيب الدروس بعد ما خلّص
  /// المتعلّم بعضها، ما ينفتح له درس متقدّم وفيه درس قبله ما خلّصه.)
  /// في الوحدة المتجاوزة أو المجتازة كل الدروس مفتوحة.
  LessonStatus lessonStatus(String lessonId) {
    final lesson = content.lesson(lessonId);
    if (lesson == null) return LessonStatus.locked;
    if (progress.isLessonCompleted(lessonId)) return LessonStatus.completed;
    final status = unitStatus(lesson.unitId);
    if (status == UnitStatus.locked) return LessonStatus.locked;
    final unit = content.unit(lesson.unitId)!;
    if (currentLessonIn(unit)?.id == lessonId) return LessonStatus.current;
    if (status == UnitStatus.skipped || status == UnitStatus.passed) return LessonStatus.unlocked;
    final i = unit.lessons.indexOf(lesson);
    final prevDone = unit.lessons.take(i).every((l) => progress.isLessonCompleted(l.id));
    return prevDone ? LessonStatus.unlocked : LessonStatus.locked;
  }

  bool isLessonUnlocked(String lessonId) => lessonStatus(lessonId) != LessonStatus.locked;

  /// أول درس مو مكتمل في وحدة مفتوحة، أو null لو كلها مكتملة أو الوحدة مقفلة.
  Lesson? currentLessonIn(Unit unit) {
    if (unitStatus(unit.unitId) == UnitStatus.locked) return null;
    for (final l in unit.lessons) {
      if (!progress.isLessonCompleted(l.id)) return l;
    }
    return null;
  }

  int completedCountIn(Unit unit) => unit.lessons.where((l) => progress.isLessonCompleted(l.id)).length;

  // ---------- اختبار الوحدة ----------

  /// يُفتح بعد إكمال كل دروس الوحدة (أو لو الوحدة متجاوزة، يقدر يختبر نفسه).
  bool isUnitTestUnlocked(int unitId) {
    final status = unitStatus(unitId);
    if (status == UnitStatus.locked) return false;
    if (status == UnitStatus.skipped || status == UnitStatus.passed) return true;
    final unit = content.unit(unitId)!;
    return completedCountIn(unit) == unit.lessons.length;
  }

  /// نقاط الضعف: دروس الأسئلة الخاطئة (عبر `lesson_id`)، بدون تكرار وبترتيب الوحدة.
  /// [answers] اختيار المتعلّم لكل سؤال (null = ما جاوب).
  static List<String> weakLessons(Unit unit, List<int?> answers) {
    final wrong = <String>{};
    for (var i = 0; i < unit.unitTest.length; i++) {
      final a = i < answers.length ? answers[i] : null;
      if (a == null || !unit.unitTest[i].isCorrect(a)) wrong.add(unit.unitTest[i].lessonId);
    }
    return [for (final l in unit.lessons) if (wrong.contains(l.id)) l.id];
  }

  static int scoreOf(List<ChoiceQuestion> questions, List<int?> answers) {
    var score = 0;
    for (var i = 0; i < questions.length && i < answers.length; i++) {
      final a = answers[i];
      if (a != null && questions[i].isCorrect(a)) score++;
    }
    return score;
  }

  // ---------- اختبار تحديد المستوى ----------

  /// `scoring_rule`: الوحدات بالترتيب، وأول وحدة فيها خطأ واحد على الأقل
  /// (أو «ما أعرف» = null) هي البداية. إذا الكل صح: يبدأ من آخر وحدة (6).
  static int placementStartUnit(PlacementTest test, List<int?> answers) {
    final unitIds = test.questions.map((q) => q.unitId).toSet().toList()..sort();
    for (final unitId in unitIds) {
      for (var i = 0; i < test.questions.length; i++) {
        final q = test.questions[i];
        if (q.unitId != unitId) continue;
        final a = i < answers.length ? answers[i] : null;
        if (a == null || !q.isCorrect(a)) return unitId;
      }
    }
    return unitIds.last;
  }

  // ---------- الخطوة الجاية ----------

  NextStep nextStep() {
    if (progress.placement == null) return const PlacementStep();
    for (final unit in content.units) {
      final status = unitStatus(unit.unitId);
      if (status != UnitStatus.inProgress) continue;
      final lesson = currentLessonIn(unit);
      return lesson != null ? LessonStep(lesson) : UnitTestStep(unit);
    }
    return const AllDoneStep();
  }
}
