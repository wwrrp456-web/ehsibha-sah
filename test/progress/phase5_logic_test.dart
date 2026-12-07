import 'dart:convert';
import 'dart:io';

import 'package:ehsibha_sah/content/content_repository.dart';
import 'package:ehsibha_sah/progress/models/app_settings.dart';
import 'package:ehsibha_sah/progress/models/progress.dart';
import 'package:ehsibha_sah/progress/progress_controller.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:ehsibha_sah/progress/progression_rules.dart';
import 'package:ehsibha_sah/progress/weak_spots.dart';
import 'package:ehsibha_sah/reports/report.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ContentLibrary lib;
  setUpAll(() async => lib = await ContentRepository(rootBundle).load());

  group('احتساب تحديد المستوى (scoring_rule)', () {
    List<int?> allCorrect() => [for (final q in lib.placementTest.questions) q.answerIndex];

    test('الكل صح ← الوحدة 6', () {
      expect(ProgressionRules.placementStartUnit(lib.placementTest, allCorrect()), 6);
    });

    test('أول وحدة فيها خطأ هي البداية، حتى لو الباقي صح', () {
      final a = allCorrect();
      final qs = lib.placementTest.questions;
      final i = qs.indexWhere((q) => q.unitId == 3);
      a[i] = (qs[i].answerIndex + 1) % qs[i].choices.length;
      expect(ProgressionRules.placementStartUnit(lib.placementTest, a), 3);
    });

    test('«ما أعرف» (null) يعدّ خطأ', () {
      final a = allCorrect();
      final qs = lib.placementTest.questions;
      a[qs.lastIndexWhere((q) => q.unitId == 2)] = null;
      expect(ProgressionRules.placementStartUnit(lib.placementTest, a), 2);
    });

    test('كله «ما أعرف» ← الوحدة 1', () {
      expect(ProgressionRules.placementStartUnit(lib.placementTest, List.filled(12, null)), 1);
    });

    test('النتيجة تتحفظ والوحدات قبل البداية «متجاوزة»', () async {
      final c = ProviderContainer(overrides: [
        progressStoreProvider.overrideWithValue(InMemoryProgressStore()),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 7)),
      ]);
      addTearDown(c.dispose);
      final qs = lib.placementTest.questions;
      final a = allCorrect();
      final i = qs.indexWhere((q) => q.unitId == 4);
      a[i] = null;
      expect(await c.read(progressProvider.notifier).recordPlacement(lib.placementTest, a), 4);
      final p = c.read(progressProvider);
      expect(p.placement!.startUnit, 4);
      expect(p.placement!.takenOn, '2026-12-07');
      final r = ProgressionRules(lib, p);
      expect(r.unitStatus(3), UnitStatus.skipped);
      expect(r.unitStatus(4), UnitStatus.inProgress);
      expect(r.unitStatus(5), UnitStatus.locked);
    });

    test('«ابدأ من الصفر» يحفظ skippedTest', () async {
      final c = ProviderContainer(overrides: [progressStoreProvider.overrideWithValue(InMemoryProgressStore())]);
      addTearDown(c.dispose);
      await c.read(progressProvider.notifier).skipPlacement();
      expect(c.read(progressProvider).placement!.skippedTest, isTrue);
      expect(c.read(progressProvider).placement!.startUnit, 1);
    });
  });

  group('نقاط الضعف', () {
    test('بدون أخطاء: فاضية', () {
      expect(computeWeakSpots(lib, Progress.empty), isEmpty);
    });

    test('ترتيب بالأخطاء + أسئلة الاختبار الخاطئة، والتعادل بترتيب المحتوى', () {
      const p = Progress(
        exerciseMistakes: {'u1l3': 4, 'u1l1': 1, 'u2l2': 1},
        unitTests: {
          1: UnitTestRecord(
              attempts: 1, bestScore: 5, lastScore: 5, total: 8, passed: false, lastWrongLessonIds: ['u1l1', 'u1l5']),
        },
      );
      final w = computeWeakSpots(lib, p);
      // u1l1: 1 + 2 = 3، u1l3: 4، u1l5: 2، u2l2: 1
      expect(w.map((e) => e.lesson.id).toList(), ['u1l3', 'u1l1', 'u1l5', 'u2l2']);
      expect(w.first.exerciseMistakes, 4);
      expect(w[1].unitTestWrong, isTrue);
      expect(w[2].exerciseMistakes, 0);
    });

    test('الحد الأقصى 5', () {
      final p = Progress(exerciseMistakes: {for (var i = 1; i <= 8; i++) 'u1l$i': i});
      final w = computeWeakSpots(lib, p);
      expect(w.length, 5);
      expect(w.first.lesson.id, 'u1l8');
    });

    test('نشاط الأسبوع: 7 أيام واليوم الأخير', () {
      final now = DateTime(2026, 12, 7);
      final w = weekActivity(
        const Progress(
          dailyExercises: {'2026-12-07': 5, '2026-12-05': 2},
          streak: StreakState(activeDays: ['2026-12-04']),
        ),
        now,
      );
      expect(w.length, 7);
      expect(dayKey(w.last.day), '2026-12-07');
      expect(w.last.count, 5);
      expect(w[4].count, 2); // 12-05
      expect(w[3].count, 1); // 12-04 يوم نشاط بدون عدّاد
      expect(w[0].active, isFalse);
    });

    test('دقّة التمارين', () {
      expect(Progress.empty.exerciseAccuracy, isNull);
      expect(const Progress(exerciseCorrect: 9, exerciseMistakes: {'u1l1': 1}).exerciseAccuracy, 0.9);
    });
  });

  group('النسخة الاحتياطية', () {
    final progress = Progress(
      completedLessons: const {'u1l1': '2026-12-05'},
      exerciseMistakes: const {'u1l1': 2},
      unitTests: const {
        1: UnitTestRecord(attempts: 2, bestScore: 7, lastScore: 7, total: 8, passed: true, lastWrongLessonIds: ['u1l2']),
      },
      placement: const PlacementResult(startUnit: 2, takenOn: '2026-12-05'),
      streak: const StreakState(current: 2, best: 3, lastActiveDay: '2026-12-06', activeDays: ['2026-12-05', '2026-12-06']),
      exerciseCorrect: 11,
      dailyExercises: const {'2026-12-06': 4},
    );
    const settings = AppSettings(themeMode: AppThemeMode.dark, soundEnabled: false, reminderMinutes: 1230);
    const reports = [
      Report(id: '1', kind: ReportKind.exercise, lessonId: 'u1l1', questionIndex: 2, note: 'الجواب غلط', date: '2026-12-06T10:00:00.000'),
      Report(id: '2', kind: ReportKind.lesson, lessonId: 'u2l3', note: 'كلمة مو واضحة', date: '2026-12-06T11:00:00.000'),
    ];

    test('تصدير ← استيراد يرجّع نفس البيانات (تقدّم + إعدادات + بلاغات)', () {
      final text = BackupCodec.encode(progress, settings, now: DateTime(2026, 12, 7), reports: reports);
      final d = BackupCodec.decodeFull(text);
      expect(jsonEncode(d.progress.toJson()), jsonEncode(progress.toJson()));
      expect(jsonEncode(d.settings.toJson()), jsonEncode(settings.toJson()));
      expect(d.reports.map((r) => r.toJson()), reports.map((r) => r.toJson()));
      expect(d.exportedAt, startsWith('2026-12-07'));
    });

    test('نسخ قديمة بدون reports وحقول المرحلة 5 تنفتح', () {
      final old = jsonDecode(BackupCodec.encode(progress, settings)) as Map<String, dynamic>
        ..remove('reports');
      (old['progress'] as Map<String, dynamic>)
        ..remove('exercise_correct')
        ..remove('daily_exercises');
      final d = BackupCodec.decodeFull(jsonEncode(old));
      expect(d.reports, isEmpty);
      expect(d.progress.exerciseCorrect, 0);
      expect(d.progress.completedLessons, progress.completedLessons);
    });

    test('ملفات غلط ترفض برسالة عربية', () {
      for (final bad in [
        'hello',
        '{"format":"x"}',
        '{"format":"ehsibha-sah-backup","version":99}',
        '{"format":"ehsibha-sah-backup","version":1}',
        '{"format":"ehsibha-sah-backup","version":1,"progress":{"schema":1}}',
        '{"format":"ehsibha-sah-backup","version":1,"progress":${jsonEncode(progress.toJson())},"reports":5}',
        '{"format":"ehsibha-sah-backup","version":1,"progress":${jsonEncode(progress.toJson())},"reports":[{"id":1}]}',
      ]) {
        expect(() => BackupCodec.decodeFull(bad), throwsFormatException, reason: bad);
      }
    });

    test('التطبيق يستبدل كل شي ويحفظ في المخزن', () async {
      final store = InMemoryProgressStore();
      final c = ProviderContainer(overrides: [
        progressStoreProvider.overrideWithValue(store),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 7)),
      ]);
      addTearDown(c.dispose);
      await c.read(reportsProvider.notifier).add(kind: ReportKind.lesson, lessonId: 'u9l9', note: 'قديم');
      await c.read(backupServiceProvider).apply(BackupData(progress, settings, reports));
      expect(c.read(progressProvider).placement!.startUnit, 2);
      expect(c.read(settingsProvider).reminderMinutes, 1230);
      expect(c.read(reportsProvider).length, 2);
      expect(store.progress.exerciseCorrect, 11);
      expect(store.settings.soundEnabled, isFalse);
      expect(store.reports.length, 2);
      // تصدير بعد الاستيراد يرجّع نفس الشي
      final again = BackupCodec.decodeFull(c.read(backupServiceProvider).export());
      expect(again.reports.length, 2);
    });
  });

  group('مخزن البلاغات', () {
    test('إضافة، الأحدث أولاً، حذف، ويتحفظ', () async {
      final store = InMemoryProgressStore();
      var t = DateTime(2026, 12, 7, 9);
      final c = ProviderContainer(overrides: [
        progressStoreProvider.overrideWithValue(store),
        clockProvider.overrideWithValue(() => t = t.add(const Duration(minutes: 1))),
      ]);
      addTearDown(c.dispose);
      final n = c.read(reportsProvider.notifier);
      final a = await n.add(kind: ReportKind.exercise, lessonId: 'u1l2', questionIndex: 1, note: '  غلط  ');
      await n.add(kind: ReportKind.lesson, lessonId: 'u1l3', note: 'ثاني');
      expect(c.read(reportsProvider).first.lessonId, 'u1l3');
      expect(a.note, 'غلط');
      expect(a.questionIndex, 1);
      expect(a.date, startsWith('2026-12-07T09'));
      expect(store.reports.length, 2);
      await n.remove(a.id);
      expect(c.read(reportsProvider).map((r) => r.lessonId), ['u1l3']);
      await n.clear();
      expect(store.reports, isEmpty);
    });

    test('SharedPrefs: حفظ وقراءة وتسامح مع التالف', () async {
      SharedPreferencesMock.setUp();
      final prefs = await SharedPreferencesMock.get();
      final s = SharedPrefsProgressStore(prefs);
      const r = Report(id: 'a', kind: ReportKind.unitTest, lessonId: 'u1l1', questionIndex: 0, note: 'x', date: '2026-12-07T00:00:00');
      await s.saveReports([r]);
      expect(s.loadReports().single.kind, ReportKind.unitTest);
      await prefs.setString(SharedPrefsProgressStore.reportsKey, 'garbage');
      expect(s.loadReports(), isEmpty);
    });

    test('نص المشاركة', () {
      final t = reportsAsText(const [
        Report(id: '1', kind: ReportKind.exercise, lessonId: 'u1l1', questionIndex: 0, note: 'غلط', date: '2026-12-07T00:00:00'),
      ]);
      expect(t, contains('u1l1 · السؤال 1'));
      expect(t, contains('غلط'));
    });
  });

  test('ملفات الصوت موجودة وصالحة (WAV)', () {
    for (final n in ['correct', 'complete']) {
      final b = File('assets/sounds/$n.wav').readAsBytesSync();
      expect(String.fromCharCodes(b.sublist(0, 4)), 'RIFF');
      expect(b.length, greaterThan(1000));
    }
  });
}

/// مساعد صغير لـ SharedPreferences في الاختبارات.
class SharedPreferencesMock {
  static void setUp() => SharedPreferences.setMockInitialValues({});
  static Future<SharedPreferences> get() => SharedPreferences.getInstance();
}
