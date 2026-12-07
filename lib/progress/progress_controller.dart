import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../content/clarifications.dart';
import '../content/content_repository.dart';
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
    await _commit(state.copyWith(completedLessons: completed, streak: state.streak.recordActivity(now)));
  }

  /// كل إجابة خاطئة في تمرين (لنقاط الضعف).
  Future<void> recordExerciseMistake(String lessonId) => _commit(state.copyWith(
        exerciseMistakes: {...state.exerciseMistakes, lessonId: (state.exerciseMistakes[lessonId] ?? 0) + 1},
      ));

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

/// قواعد القفل والفتح على التقدّم الحالي. null لين يتحمّل المحتوى.
final rulesProvider = Provider<ProgressionRules?>((ref) {
  final content = ref.watch(contentProvider).value;
  if (content == null) return null;
  return ProgressionRules(content, ref.watch(progressProvider));
});

/// تصدير التقدّم والإعدادات كنص JSON (للنسخة الاحتياطية).
String exportBackup(WidgetRef ref) =>
    BackupCodec.encode(ref.read(progressProvider), ref.read(settingsProvider));

/// استيراد نسخة احتياطية. يرمي FormatException برسالة عربية واضحة لو الملف غلط.
Future<void> importBackup(WidgetRef ref, String text) async {
  final (progress, settings) = BackupCodec.decode(text);
  await ref.read(progressProvider.notifier).replaceAll(progress);
  await ref.read(settingsProvider.notifier).update((_) => settings);
}
