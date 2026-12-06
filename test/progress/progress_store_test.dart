import 'dart:convert';

import 'package:ehsibha_sah/core/theme/app_tokens.dart';
import 'package:ehsibha_sah/progress/models/app_settings.dart';
import 'package:ehsibha_sah/progress/models/progress.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const sample = Progress(
    completedLessons: {'u1l1': '2026-12-05', 'u1l2': '2026-12-06'},
    exerciseMistakes: {'u1l2': 3},
    unitTests: {
      1: UnitTestRecord(attempts: 2, bestScore: 7, lastScore: 7, total: 8, passed: true, lastWrongLessonIds: ['u1l4']),
    },
    placement: PlacementResult(startUnit: 1, takenOn: '2026-12-05'),
    streak: StreakState(current: 2, best: 2, lastActiveDay: '2026-12-06', activeDays: ['2026-12-05', '2026-12-06']),
  );

  void expectSame(Progress a, Progress b) => expect(jsonEncode(a.toJson()), jsonEncode(b.toJson()));

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('تحويل التقدّم لـ JSON والرجوع بدون فقد', () {
    final back = Progress.fromJson(jsonDecode(jsonEncode(sample.toJson())) as Map<String, dynamic>);
    expectSame(back, sample);
    expect(back.isLessonCompleted('u1l2'), isTrue);
    expect(back.isUnitTestPassed(1), isTrue);
  });

  test('إكمال درس يبقى بعد إعادة فتح التطبيق', () async {
    final store = await SharedPrefsProgressStore.open();
    expect(store.loadProgress().completedLessons, isEmpty);
    await store.saveProgress(const Progress(completedLessons: {'u1l1': '2026-12-06'}));

    // «إعادة فتح»: نسخة جديدة من التخزين تقرأ من نفس المكان.
    final reopened = SharedPrefsProgressStore(await SharedPreferences.getInstance());
    expect(reopened.loadProgress().isLessonCompleted('u1l1'), isTrue);
  });

  test('تقدّم تالف: يبدأ فاضي ويحتفظ بنسخة من التالف', () async {
    SharedPreferences.setMockInitialValues({SharedPrefsProgressStore.progressKey: '{not json'});
    final prefs = await SharedPreferences.getInstance();
    final store = SharedPrefsProgressStore(prefs);
    expect(store.loadProgress().completedLessons, isEmpty);
    expect(prefs.getString(SharedPrefsProgressStore.corruptBackupKey), '{not json');
  });

  test('تقدّم من نسخة أحدث يُرفض بدل ما يُقرأ غلط', () {
    expect(() => Progress.fromJson({'schema': 99}), throwsFormatException);
  });

  test('الإعدادات تنحفظ، والقيم الغريبة ترجع للافتراضي', () async {
    final store = await SharedPrefsProgressStore.open();
    expect(store.loadSettings().themeMode, AppThemeMode.system);
    await store.saveSettings(const AppSettings(
      themeMode: AppThemeMode.dark,
      lessonTextScale: LessonTextScale.xlarge,
      soundEnabled: false,
      reminderMinutes: 20 * 60 + 30,
    ));
    final s = SharedPrefsProgressStore(await SharedPreferences.getInstance()).loadSettings();
    expect(s.themeMode, AppThemeMode.dark);
    expect(s.lessonTextScale, LessonTextScale.xlarge);
    expect(s.soundEnabled, isFalse);
    expect(s.reminderMinutes, 1230);

    final odd = AppSettings.fromJson({'theme_mode': 'purple', 'lesson_text_scale': 7, 'reminder_minutes': 5000});
    expect(odd.themeMode, AppThemeMode.system);
    expect(odd.lessonTextScale, LessonTextScale.normal);
    expect(odd.reminderMinutes, isNull);
  });

  group('النسخة الاحتياطية', () {
    test('تصدير ثم استيراد يرجّع نفس التقدّم والإعدادات', () {
      const settings = AppSettings(themeMode: AppThemeMode.light, soundEnabled: false);
      final text = BackupCodec.encode(sample, settings, now: DateTime(2026, 12, 6));
      final (p, s) = BackupCodec.decode(text);
      expectSame(p, sample);
      expect(s.themeMode, AppThemeMode.light);
      expect(s.soundEnabled, isFalse);
    });

    test('ملف غريب يُرفض برسالة واضحة', () {
      expect(() => BackupCodec.decode('hello'), throwsFormatException);
      expect(() => BackupCodec.decode('{"format":"other"}'), throwsFormatException);
    });
  });

  group('السلسلة اليومية', () {
    test('نفس اليوم ما يزيد، واليوم اللي بعده يزيد، والفجوة ترجّعها 1', () {
      var s = const StreakState();
      s = s.recordActivity(DateTime(2026, 12, 1, 9));
      expect(s.current, 1);
      s = s.recordActivity(DateTime(2026, 12, 1, 22));
      expect(s.current, 1);
      s = s.recordActivity(DateTime(2026, 12, 2, 8));
      expect(s.current, 2);
      s = s.recordActivity(DateTime(2026, 12, 3));
      expect(s.current, 3);
      expect(s.best, 3);
      s = s.recordActivity(DateTime(2026, 12, 6));
      expect(s.current, 1);
      expect(s.best, 3);
      expect(s.activeDays, ['2026-12-01', '2026-12-02', '2026-12-03', '2026-12-06']);
    });

    test('السلسلة المعروضة تصير 0 لو فات يوم كامل', () {
      final s = const StreakState().recordActivity(DateTime(2026, 12, 1));
      expect(s.currentAsOf(DateTime(2026, 12, 2)), 1);
      expect(s.currentAsOf(DateTime(2026, 12, 3)), 0);
    });

    test('يعدّي آخر الشهر والسنة صح', () {
      final s = const StreakState().recordActivity(DateTime(2026, 12, 31)).recordActivity(DateTime(2027, 1, 1));
      expect(s.current, 2);
    });
  });
}
