import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../content/clarifications.dart';
import '../content/content_repository.dart';
import '../content/life_content.dart';
import '../content/tricks_content.dart';
import '../review/spaced_review.dart';
import '../reports/report.dart';
import 'models/app_settings.dart';
import 'models/progress.dart';
import 'progress_store.dart';
import 'progression_rules.dart';

/// مكان الحفظ. يُستبدل في main.dart بـ SharedPrefsProgressStore،
/// وفي الاختبارات بـ InMemoryProgressStore.
final progressStoreProvider = Provider<ProgressStore>(
  (ref) => throw UnimplementedError('progressStoreProvider لازم يُعطى قيمة في ProviderScope'),
);

/// الساعة (تُستبدل في الاختبارات عشان السلسلة اليومية).
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// تقدّم المتعلّم. كل عملية تحدّث الحالة وتحفظ فوراً.
class ProgressController extends Notifier<Progress> {
  ProgressStore get _store => ref.read(progressStoreProvider);
  DateTime _now() => ref.read(clockProvider)();

  @override
  Progress build() => _store.loadProgress();

  Future<void> _commit(Progress next) async {
    state = next;
    await _store.saveProgress(next);
  }

  /// يُستدعى لما يحل المتعلّم التمارين الثلاثة صح (ولو بعد محاولات).
  /// إكمال درس مكتمل من قبل ما يغيّر تاريخه.
  Future<void> completeLesson(String lessonId) async {
    final now = _now();
    final completed = state.isLessonCompleted(lessonId)
        ? state.completedLessons
        : {...state.completedLessons, lessonId: dayKey(now)};
    // أول إكمال يدخل الدرس المراجعة المتباعدة (يرجع بكرة).
    final reviews = state.reviews.containsKey(lessonId)
        ? state.reviews
        : {...state.reviews, lessonId: SpacedReview.firstSchedule(now)};
    await _commit(state.copyWith(
      completedLessons: completed,
      reviews: reviews,
      streak: state.streak.recordActivity(now),
    ));
  }

  /// نتيجة مراجعة درس واحد في جلسة المراجعة اليومية.
  Future<void> recordReview(String lessonId, {required int correct, required int total}) async {
    final now = _now();
    final item = SpacedReview.itemsOf(state)[lessonId] ?? SpacedReview.firstSchedule(now);
    await _commit(state.copyWith(
      reviews: {...state.reviews, lessonId: SpacedReview.applyResult(item, correct: correct, total: total, now: now)},
      streak: state.streak.recordActivity(now),
    ));
  }

  /// خلّص أسئلة حيلة في «صندوق الحيل». يحسب في السلسلة اليومية.
  Future<void> completeTrick(String trickId) async {
    final now = _now();
    await _commit(state.copyWith(
      tricksDone: state.tricksDone.containsKey(trickId) ? state.tricksDone : {...state.tricksDone, trickId: dayKey(now)},
      streak: state.streak.recordActivity(now),
    ));
  }

  /// نتيجة «التحدي السريع»: نحفظ الأحسن بس.
  Future<void> recordTrickChallenge(int score) async {
    final best = state.trickChallengeBest;
    await _commit(state.copyWith(
      trickChallengeBest: best == null || score > best ? score : best,
      streak: state.streak.recordActivity(_now()),
    ));
  }

  /// كل إجابة خاطئة في تمرين (لنقاط الضعف).
  Future<void> recordExerciseMistake(String lessonId) => _commit(state.copyWith(
        exerciseMistakes: {...state.exerciseMistakes, lessonId: (state.exerciseMistakes[lessonId] ?? 0) + 1},
      ));

  /// تمرين انحلّ صح (لدقّة التمارين ولرسم الأسبوع).
  Future<void> recordExerciseCorrect() {
    final today = dayKey(_now());
    final daily = {...state.dailyExercises, today: (state.dailyExercises[today] ?? 0) + 1};
    if (daily.length > Progress.keepDailyDays) {
      final keys = daily.keys.toList()..sort();
      for (final k in keys.take(daily.length - Progress.keepDailyDays)) {
        daily.remove(k);
      }
    }
    return _commit(state.copyWith(exerciseCorrect: state.exerciseCorrect + 1, dailyExercises: daily));
  }

  /// نتيجة محاولة اختبار وحدة. يرجّع السجل الجديد.
  Future<UnitTestRecord> recordUnitTest(Unit unit, List<int?> answers) async {
    final score = ProgressionRules.scoreOf(unit.unitTest, answers);
    final total = unit.unitTest.length;
    final passed = ProgressionRules.isPassingScore(score, total);
    final old = state.unitTests[unit.unitId];
    final record = UnitTestRecord(
      attempts: (old?.attempts ?? 0) + 1,
      bestScore: old == null || score > old.bestScore ? score : old.bestScore,
      lastScore: score,
      total: total,
      passed: passed || (old?.passed ?? false),
      lastWrongLessonIds: ProgressionRules.weakLessons(unit, answers),
    );
    await _commit(state.copyWith(
      unitTests: {...state.unitTests, unit.unitId: record},
      streak: state.streak.recordActivity(_now()),
    ));
    return record;
  }

  /// نتيجة اختبار تحديد المستوى ([answers] null = «ما أعرف»).
  Future<int> recordPlacement(PlacementTest test, List<int?> answers) async {
    final start = ProgressionRules.placementStartUnit(test, answers);
    await _commit(state.copyWith(placement: PlacementResult(startUnit: start, takenOn: dayKey(_now()))));
    return start;
  }

  /// المتعلّم اختار يبدأ من الصفر بدون اختبار تحديد المستوى.
  Future<void> skipPlacement() => _commit(
        state.copyWith(placement: PlacementResult(startUnit: 1, takenOn: dayKey(_now()), skippedTest: true)),
      );

  /// استيراد نسخة احتياطية: يستبدل التقدّم كامل.
  Future<void> replaceAll(Progress progress) => _commit(progress);
}

final progressProvider = NotifierProvider<ProgressController, Progress>(ProgressController.new);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(progressStoreProvider).loadSettings();

  Future<void> update(AppSettings Function(AppSettings) change) async {
    state = change(state);
    await ref.read(progressStoreProvider).saveSettings(state);
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

/// المحتوى كامل (يتحمّل مرة وحدة من الـ assets).
final contentRepositoryProvider = Provider<ContentRepository>((ref) => ContentRepository(rootBundle));
final contentProvider = FutureProvider<ContentLibrary>((ref) => ref.watch(contentRepositoryProvider).load());

/// توضيحات معيار (ملف منفصل عن المحتوى الأصلي). لو فشل التحميل: فاضية.
final clarificationsProvider = FutureProvider<Clarifications>((ref) => Clarifications.load(rootBundle));

/// «من حياتك» و«خريطة الدرس» وأسئلة المراجعة (assets/life/، منفصلة عن المحتوى الأصلي).
final lifeProvider = FutureProvider<LifeLibrary>((ref) => LifeLibrary.load(rootBundle));

/// «صندوق الحيل»: حيل جدول الضرب والقسمة (assets/tricks/، منفصل عن المحتوى الأصلي).
final tricksProvider = FutureProvider<TricksLibrary>((ref) => TricksLibrary.load(rootBundle));

/// قواعد القفل والفتح على التقدّم الحالي. null لين يتحمّل المحتوى.
final rulesProvider = Provider<ProgressionRules?>((ref) {
  final content = ref.watch(contentProvider).value;
  if (content == null) return null;
  return ProgressionRules(content, ref.watch(progressProvider));
});

/// بلاغات الأخطاء المحفوظة محلياً (الأحدث أولاً).
class ReportsController extends Notifier<List<Report>> {
  @override
  List<Report> build() => ref.read(progressStoreProvider).loadReports();

  Future<Report> add({
    required ReportKind kind,
    required String lessonId,
    int? questionIndex,
    required String note,
  }) async {
    final now = ref.read(clockProvider)();
    final report = Report(
      id: '${now.microsecondsSinceEpoch}-${state.length}',
      kind: kind,
      lessonId: lessonId,
      questionIndex: questionIndex,
      note: note.trim(),
      date: now.toIso8601String(),
    );
    await _set([report, ...state]);
    return report;
  }

  Future<void> remove(String id) => _set([for (final r in state) if (r.id != id) r]);

  Future<void> clear() => _set(const []);

  Future<void> replaceAll(List<Report> reports) => _set(reports);

  Future<void> _set(List<Report> next) async {
    state = next;
    await ref.read(progressStoreProvider).saveReports(next);
  }
}

final reportsProvider = NotifierProvider<ReportsController, List<Report>>(ReportsController.new);

/// النسخة الاحتياطية: تصدير (تقدّم + إعدادات + بلاغات) وتطبيق نسخة تم التحقق منها.
class BackupService {
  BackupService(this._ref);
  final Ref _ref;

  String export() => BackupCodec.encode(
        _ref.read(progressProvider),
        _ref.read(settingsProvider),
        now: _ref.read(clockProvider)(),
        reports: _ref.read(reportsProvider),
      );

  /// يستبدل كل شي بمحتوى [data] (استدعِه بعد تأكيد المستخدم).
  Future<void> apply(BackupData data) async {
    await _ref.read(progressProvider.notifier).replaceAll(data.progress);
    await _ref.read(settingsProvider.notifier).update((_) => data.settings);
    await _ref.read(reportsProvider.notifier).replaceAll(data.reports);
  }
}

final backupServiceProvider = Provider<BackupService>(BackupService.new);
