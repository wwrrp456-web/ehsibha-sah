import 'package:flutter/foundation.dart';

import 'review_item.dart';

export 'review_item.dart';

/// يوم محلي بصيغة "yyyy-MM-dd" (بدون وقت ولا منطقة زمنية) للسلسلة اليومية.
String dayKey(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

DateTime parseDayKey(String key) {
  final p = key.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

/// سجل اختبار وحدة واحدة.
@immutable
class UnitTestRecord {
  const UnitTestRecord({
    required this.attempts,
    required this.bestScore,
    required this.lastScore,
    required this.total,
    required this.passed,
    required this.lastWrongLessonIds,
  });

  final int attempts;
  final int bestScore;
  final int lastScore;
  final int total;

  /// نجح مرة على الأقل (يبقى true حتى لو رسب بعدها في إعادة).
  final bool passed;

  /// الدروس المرتبطة بأسئلة آخر محاولة الخاطئة (نقاط الضعف).
  final List<String> lastWrongLessonIds;

  Map<String, dynamic> toJson() => {
        'attempts': attempts,
        'best': bestScore,
        'last': lastScore,
        'total': total,
        'passed': passed,
        'last_wrong_lessons': lastWrongLessonIds,
      };

  factory UnitTestRecord.fromJson(Map<String, dynamic> j) => UnitTestRecord(
        attempts: j['attempts'] as int,
        bestScore: j['best'] as int,
        lastScore: j['last'] as int,
        total: j['total'] as int,
        passed: j['passed'] as bool,
        lastWrongLessonIds: (j['last_wrong_lessons'] as List).cast<String>(),
      );
}

/// السلسلة اليومية (Streak).
@immutable
class StreakState {
  const StreakState({this.current = 0, this.best = 0, this.lastActiveDay, this.activeDays = const []});

  final int current;
  final int best;

  /// آخر يوم نشاط "yyyy-MM-dd"، أو null لو ما بدأ.
  final String? lastActiveDay;

  /// أيام النشاط الأخيرة (للرئيسية «آخر 7 أيام» وللإحصائيات)، مرتبة تصاعدياً.
  final List<String> activeDays;

  static const keepDays = 60;

  /// السلسلة كما تظهر اليوم: لو فات يوم بدون نشاط تصير 0 (بدون ما نعدّل المحفوظ).
  int currentAsOf(DateTime now) {
    if (lastActiveDay == null) return 0;
    final diff = DateTime(now.year, now.month, now.day).difference(parseDayKey(lastActiveDay!)).inDays;
    return diff <= 1 ? current : 0;
  }

  /// تسجيل نشاط في يوم [now]. نفس اليوم ما يغيّر شي، واليوم اللي بعده يزيد 1،
  /// وأي فجوة ترجّع السلسلة لـ 1.
  StreakState recordActivity(DateTime now) {
    final today = dayKey(now);
    if (lastActiveDay == today) return this;
    var next = 1;
    if (lastActiveDay != null) {
      final diff = DateTime(now.year, now.month, now.day).difference(parseDayKey(lastActiveDay!)).inDays;
      if (diff == 1) next = current + 1;
      if (diff < 0) return this; // ساعة الجوال رجعت ورا: نتجاهل
    }
    final days = [...activeDays.where((d) => d != today), today]..sort();
    return StreakState(
      current: next,
      best: next > best ? next : best,
      lastActiveDay: today,
      activeDays: days.length > keepDays ? days.sublist(days.length - keepDays) : days,
    );
  }

  Map<String, dynamic> toJson() => {
        'current': current,
        'best': best,
        'last_active_day': lastActiveDay,
        'active_days': activeDays,
      };

  factory StreakState.fromJson(Map<String, dynamic> j) => StreakState(
        current: j['current'] as int,
        best: j['best'] as int,
        lastActiveDay: j['last_active_day'] as String?,
        activeDays: (j['active_days'] as List).cast<String>(),
      );
}

/// نتيجة اختبار تحديد المستوى.
@immutable
class PlacementResult {
  const PlacementResult({required this.startUnit, required this.takenOn, this.skippedTest = false});

  /// الوحدة اللي يبدأ منها. الوحدات قبلها «متجاوزة» ومفتوحة.
  final int startUnit;
  final String takenOn;

  /// المتعلّم تخطّى الاختبار وبدأ من الوحدة 1.
  final bool skippedTest;

  Map<String, dynamic> toJson() => {'start_unit': startUnit, 'taken_on': takenOn, 'skipped_test': skippedTest};

  factory PlacementResult.fromJson(Map<String, dynamic> j) => PlacementResult(
        startUnit: j['start_unit'] as int,
        takenOn: j['taken_on'] as String,
        skippedTest: (j['skipped_test'] as bool?) ?? false,
      );
}

/// كل تقدّم المتعلّم المحفوظ محلياً. غير قابل للتعديل: كل تغيير يرجّع نسخة جديدة.
/// مفتاح الدرس هو `id` من المحتوى (مثل "u3l5").
@immutable
class Progress {
  const Progress({
    this.completedLessons = const {},
    this.exerciseMistakes = const {},
    this.unitTests = const {},
    this.placement,
    this.streak = const StreakState(),
    this.exerciseCorrect = 0,
    this.dailyExercises = const {},
    this.reviews = const {},
    this.tricksDone = const {},
    this.trickChallengeBest,
  });

  /// رقم نسخة البنية: لو تغيّرت البنية لاحقاً نرفعه ونكتب ترقية في fromJson.
  static const schemaVersion = 1;
  static const empty = Progress();

  /// الدرس ← يوم إكماله "yyyy-MM-dd".
  final Map<String, String> completedLessons;

  /// الدرس ← عدد الإجابات الخاطئة في تمارينه (لنقاط الضعف في الإحصائيات).
  final Map<String, int> exerciseMistakes;

  /// رقم الوحدة ← سجل اختبارها.
  final Map<int, UnitTestRecord> unitTests;

  /// null = ما سوّى اختبار تحديد المستوى بعد (يُعرض في أول تشغيل).
  final PlacementResult? placement;
  final StreakState streak;

  /// عدد التمارين اللي انحلّت صح (لدقّة التمارين في الإحصائيات). حقل اختياري في JSON.
  final int exerciseCorrect;

  /// اليوم ← عدد التمارين المحلولة صح فيه (لرسم الأسبوع). نحتفظ بآخر [keepDailyDays] يوم.
  final Map<String, int> dailyExercises;

  static const keepDailyDays = 30;

  /// الدرس ← حالته في المراجعة المتباعدة (lib/review/spaced_review.dart).
  /// الدروس المكتملة قبل هذي الميزة ما لها مدخل هنا وتُحسب تلقائياً.
  final Map<String, ReviewItem> reviews;

  /// «صندوق الحيل»: الحيلة ← يوم إكمالها "yyyy-MM-dd".
  final Map<String, String> tricksDone;

  /// أحسن نتيجة في «التحدي السريع» (null لو ما لعبه).
  final int? trickChallengeBest;

  /// دقّة التمارين 0..1، أو null لو ما حل شي بعد.
  double? get exerciseAccuracy {
    final wrong = exerciseMistakes.values.fold<int>(0, (a, b) => a + b);
    final total = exerciseCorrect + wrong;
    return total == 0 ? null : exerciseCorrect / total;
  }

  bool isLessonCompleted(String lessonId) => completedLessons.containsKey(lessonId);
  bool isUnitTestPassed(int unitId) => unitTests[unitId]?.passed ?? false;

  Progress copyWith({
    Map<String, String>? completedLessons,
    Map<String, int>? exerciseMistakes,
    Map<int, UnitTestRecord>? unitTests,
    PlacementResult? placement,
    StreakState? streak,
    int? exerciseCorrect,
    Map<String, int>? dailyExercises,
    Map<String, ReviewItem>? reviews,
    Map<String, String>? tricksDone,
    int? trickChallengeBest,
  }) =>
      Progress(
        completedLessons: completedLessons ?? this.completedLessons,
        exerciseMistakes: exerciseMistakes ?? this.exerciseMistakes,
        unitTests: unitTests ?? this.unitTests,
        placement: placement ?? this.placement,
        streak: streak ?? this.streak,
        exerciseCorrect: exerciseCorrect ?? this.exerciseCorrect,
        dailyExercises: dailyExercises ?? this.dailyExercises,
        reviews: reviews ?? this.reviews,
        tricksDone: tricksDone ?? this.tricksDone,
        trickChallengeBest: trickChallengeBest ?? this.trickChallengeBest,
      );

  Map<String, dynamic> toJson() => {
        'schema': schemaVersion,
        'completed_lessons': completedLessons,
        'exercise_mistakes': exerciseMistakes,
        'unit_tests': {for (final e in unitTests.entries) '${e.key}': e.value.toJson()},
        'placement': placement?.toJson(),
        'streak': streak.toJson(),
        'exercise_correct': exerciseCorrect,
        'daily_exercises': dailyExercises,
        'reviews': {for (final e in reviews.entries) e.key: e.value.toJson()},
        'tricks_done': tricksDone,
        'trick_challenge_best': trickChallengeBest,
      };

  /// يرمي FormatException لو البيانات تالفة أو من نسخة أحدث ما نعرفها.
  factory Progress.fromJson(Map<String, dynamic> j) {
    final schema = j['schema'];
    if (schema is! int || schema < 1 || schema > schemaVersion) {
      throw FormatException('نسخة تقدّم غير مدعومة: $schema');
    }
    try {
      return Progress(
        completedLessons: Map<String, String>.from(j['completed_lessons'] as Map),
        exerciseMistakes: Map<String, int>.from(j['exercise_mistakes'] as Map),
        unitTests: {
          for (final e in (j['unit_tests'] as Map<String, dynamic>).entries)
            int.parse(e.key): UnitTestRecord.fromJson(e.value as Map<String, dynamic>),
        },
        placement: j['placement'] == null ? null : PlacementResult.fromJson(j['placement'] as Map<String, dynamic>),
        streak: StreakState.fromJson(j['streak'] as Map<String, dynamic>),
        // حقلان اختياريان (أُضيفا في المرحلة 5): النسخ القديمة بدونهما تنفتح عادي.
        exerciseCorrect: (j['exercise_correct'] as int?) ?? 0,
        dailyExercises: j['daily_exercises'] == null ? const {} : Map<String, int>.from(j['daily_exercises'] as Map),
        // اختياري (أُضيف مع المراجعة المتباعدة): النسخ القديمة بدونه تنفتح عادي.
        reviews: j['reviews'] == null
            ? const {}
            : {
                for (final e in (j['reviews'] as Map<String, dynamic>).entries)
                  e.key: ReviewItem.fromJson(e.value as Map<String, dynamic>),
              },
        // اختياريان (أُضيفا مع «صندوق الحيل»): النسخ القديمة بدونهما تنفتح عادي.
        tricksDone: j['tricks_done'] == null ? const {} : Map<String, String>.from(j['tricks_done'] as Map),
        trickChallengeBest: j['trick_challenge_best'] as int?,
      );
    } on TypeError catch (e) {
      throw FormatException('بيانات تقدّم تالفة: $e');
    }
  }
}
