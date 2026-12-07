import 'package:ehsibha_sah/features/settings/reports_screen.dart';
import 'package:ehsibha_sah/features/shell/app_shell.dart';
import 'package:ehsibha_sah/platform/backup_files.dart';
import 'package:ehsibha_sah/platform/reminder_service.dart';
import 'package:ehsibha_sah/platform/sound_service.dart';
import 'package:ehsibha_sah/progress/models/app_settings.dart';
import 'package:ehsibha_sah/progress/models/progress.dart';
import 'package:ehsibha_sah/progress/progress_controller.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:ehsibha_sah/reports/report.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_app.dart';

class FakeReminder implements ReminderService {
  bool grant = true;
  final calls = <String>[];
  @override
  Future<bool> requestPermission() async {
    calls.add('permission');
    return grant;
  }

  @override
  Future<void> schedule(int minutes) async => calls.add('schedule:$minutes');
  @override
  Future<void> cancel() async => calls.add('cancel');
}

class FakeSound implements SoundService {
  final played = <SoundEffect>[];
  @override
  Future<void> play(SoundEffect effect) async => played.add(effect);
}

class FakeFiles implements BackupFiles {
  final shared = <(String, String)>[];
  String? toPick;
  @override
  Future<void> share(String fileName, String content, {String? subject}) async => shared.add((fileName, content));
  @override
  Future<String?> pickText() async => toPick;
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

/// يمرّر القائمة لين يظهر العنصر فوق شريط التنقّل.
Future<void> reveal(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(f, 300);
  await tester.drag(find.byType(ListView).last, const Offset(0, -120));
  await tester.pumpAndSettle();
}

Future<void> confirmDialog(WidgetTester tester) async {
  await tester.tap(find.descendant(of: find.byType(Dialog), matching: find.byType(TextButton)).last);
  await tester.pumpAndSettle();
}

Future<void> toExercises(WidgetTester tester) async {
  for (var i = 0; i < 10 && find.text('يلا نتمرّن').evaluate().isEmpty; i++) {
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('يلا نتمرّن'));
  await settle(tester);
}

const placed = PlacementResult(startUnit: 1, takenOn: '2026-12-05');

void main() {
  group('تحديد المستوى', () {
    testWidgets('اختبار كامل: 12 سؤال، وأول خطأ في الوحدة 2 ← البداية من 2 والوحدة 1 متجاوزة', (tester) async {
      final store = InMemoryProgressStore();
      await pumpApp(tester, store);
      await tester.tap(find.text('حدّد مستواي'));
      await tester.pumpAndSettle();
      expect(find.text('اختبار تحديد المستوى'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('placement-start')));
      await tester.pumpAndSettle();
      // الوحدة 1: سؤالين صح (answer_index: 1، 1)، ثم «ما أعرف» في أول سؤال بالوحدة 2.
      await tester.tap(find.byKey(const ValueKey('placement-choice-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('placement-choice-1')));
      await tester.pumpAndSettle();
      expect(find.text('السؤال 3 من 12'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('placement-dontknow')));
      await tester.pumpAndSettle();
      for (var i = 4; i <= 12; i++) {
        expect(find.text('السؤال $i من 12'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('placement-choice-0')));
        await tester.pumpAndSettle();
      }
      expect(find.byKey(const ValueKey('placement-result-title')), findsOneWidget);
      expect(find.text('ابتداءً من الوحدة 2'), findsOneWidget);
      expect(store.progress.placement!.startUnit, 2);
      expect(store.progress.placement!.skippedTest, isFalse);
      await tester.tap(find.byKey(const ValueKey('placement-go')));
      await tester.pumpAndSettle();
      expect(find.text('نبدأ من الصفر؟'), findsNothing);
    });

    testWidgets('«ابدأ من الصفر» يتخطى الاختبار ويحفظ', (tester) async {
      final store = InMemoryProgressStore();
      await pumpApp(tester, store);
      await tester.tap(find.text('حدّد مستواي'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('placement-skip')));
      await tester.pumpAndSettle();
      expect(find.text('نبدأ من الصفر!'), findsOneWidget);
      expect(store.progress.placement!.skippedTest, isTrue);
      expect(store.progress.placement!.startUnit, 1);
    });

    testWidgets('أول تشغيل: يفتح الاختبار تلقائياً مرة وحدة', (tester) async {
      await pumpApp(tester, InMemoryProgressStore(), overrides: [autoOpenPlacementProvider.overrideWithValue(true)]);
      expect(find.text('اختبار تحديد المستوى'), findsOneWidget);
      await tester.tap(find.byTooltip('إغلاق'));
      await tester.pumpAndSettle();
      expect(find.text('نبدأ من الصفر؟'), findsOneWidget);
    });

    testWidgets('بعد تحديد المستوى ما يفتح تلقائياً', (tester) async {
      await pumpApp(tester, InMemoryProgressStore(progress: const Progress(placement: placed)),
          overrides: [autoOpenPlacementProvider.overrideWithValue(true)]);
      expect(find.text('اختبار تحديد المستوى'), findsNothing);
    });
  });

  group('الإحصائيات', () {
    testWidgets('الأرقام ونقاط الضعف و«راجع» يفتح الدرس والأسبوع', (tester) async {
      final store = InMemoryProgressStore(
        progress: const Progress(
          placement: placed,
          completedLessons: {'u1l1': '2026-12-05'},
          exerciseMistakes: {'u1l3': 4, 'u1l2': 1},
          exerciseCorrect: 36,
          dailyExercises: {'2026-12-06': 12},
          unitTests: {
            1: UnitTestRecord(attempts: 2, bestScore: 7, lastScore: 5, total: 8, passed: true, lastWrongLessonIds: ['u1l5']),
          },
          streak: StreakState(current: 2, best: 4, lastActiveDay: '2026-12-06', activeDays: ['2026-12-05', '2026-12-06']),
        ),
      );
      await pumpApp(tester, store);
      await openTab(tester, 'إحصائياتي');
      expect(find.descendant(of: find.byKey(const ValueKey('stat-accuracy')), matching: find.text('88%')), findsOneWidget);
      expect(find.byKey(const ValueKey('weak-u1l3')), findsOneWidget);
      expect(find.byKey(const ValueKey('weak-u1l5')), findsOneWidget);
      expect(find.textContaining('غلطت في سؤال منه باختبار الوحدة 1'), findsOneWidget);
      expect(find.byKey(const ValueKey('week-chart')), findsOneWidget);
      expect(find.text('12'), findsWidgets);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('unit-score-1')), 300);
      expect(find.text('أفضل نتيجة 7/8 · 2 محاولات'), findsOneWidget);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('review-u1l3')), -300);
      await tester.tap(find.byKey(const ValueKey('review-u1l3')));
      await tester.pumpAndSettle();
      expect(find.textContaining('الدرس 3'), findsWidgets);
    });

    testWidgets('بدون أخطاء: رسالة فاضية', (tester) async {
      await pumpApp(tester, InMemoryProgressStore(progress: const Progress(placement: placed)));
      await openTab(tester, 'إحصائياتي');
      expect(find.byKey(const ValueKey('weak-empty')), findsOneWidget);
    });
  });

  group('الإعدادات', () {
    testWidgets('التذكير: تفعيل ← إذن ← وقت ← جدولة، وإيقاف يلغي', (tester) async {
      final store = InMemoryProgressStore();
      final reminder = FakeReminder();
      await pumpApp(tester, store, overrides: [reminderServiceProvider.overrideWithValue(reminder)]);
      await openTab(tester, 'الإعدادات');
      final sw = find.byKey(const ValueKey('reminder-switch'));
      await reveal(tester, sw);
      await tester.tap(sw);
      await tester.pumpAndSettle();
      expect(reminder.calls, ['permission']);
      await confirmDialog(tester);
      expect(reminder.calls.last, 'schedule:1200');
      expect(store.settings.reminderMinutes, 1200);
      expect(find.byKey(const ValueKey('reminder-time')), findsOneWidget);
      await tester.tap(sw);
      await tester.pumpAndSettle();
      expect(reminder.calls.last, 'cancel');
      expect(store.settings.reminderMinutes, isNull);
    });

    testWidgets('التذكير: رفض الإذن ما يفعّل', (tester) async {
      final store = InMemoryProgressStore();
      final reminder = FakeReminder()..grant = false;
      await pumpApp(tester, store, overrides: [reminderServiceProvider.overrideWithValue(reminder)]);
      await openTab(tester, 'الإعدادات');
      final sw = find.byKey(const ValueKey('reminder-switch'));
      await reveal(tester, sw);
      await tester.tap(sw);
      await tester.pumpAndSettle();
      expect(store.settings.reminderMinutes, isNull);
      expect(reminder.calls, ['permission']);
    });

    testWidgets('نسخة احتياطية: تصدير يشارك ملف JSON، واستيراد بعد تأكيد يستبدل', (tester) async {
      final store = InMemoryProgressStore(
        progress: const Progress(placement: placed, completedLessons: {'u1l1': '2026-12-05'}),
        reports: const [Report(id: '1', kind: ReportKind.lesson, lessonId: 'u1l1', note: 'x', date: '2026-12-05T00:00:00')],
      );
      final files = FakeFiles();
      await pumpApp(tester, store, overrides: [backupFilesProvider.overrideWithValue(files)]);
      await openTab(tester, 'الإعدادات');
      final export = find.byKey(const ValueKey('backup-export'));
      await reveal(tester, export);
      await tester.tap(export);
      await tester.pumpAndSettle();
      expect(files.shared.single.$1, 'ehsibha-sah-backup-2026-12-06.json');
      final text = files.shared.single.$2;
      expect(text, contains('ehsibha-sah-backup'));

      // نغيّر الحالة ثم نستورد النسخة.
      await tester.runAsync(() async {});
      final container = ProviderScope.containerOf(tester.element(find.byType(EhsibhaAppFinder.type)));
      await container.read(progressProvider.notifier).replaceAll(Progress.empty);
      files.toPick = text;
      await tester.tap(find.byKey(const ValueKey('backup-import')));
      await tester.pumpAndSettle();
      expect(find.text('نستبدل بياناتك؟'), findsOneWidget);
      // إلغاء: ما يتغير شي
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(store.progress.completedLessons, isEmpty);
      await tester.tap(find.byKey(const ValueKey('backup-import')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('backup-confirm')));
      await tester.pumpAndSettle();
      expect(store.progress.completedLessons.keys, ['u1l1']);
      expect(store.reports.length, 1);
    });

    testWidgets('نسخة احتياطية غلط: رسالة وما يتغير شي', (tester) async {
      final store = InMemoryProgressStore(progress: const Progress(placement: placed));
      final files = FakeFiles()..toPick = '{"hello":1}';
      await pumpApp(tester, store, overrides: [backupFilesProvider.overrideWithValue(files)]);
      await openTab(tester, 'الإعدادات');
      final imp = find.byKey(const ValueKey('backup-import'));
      await reveal(tester, imp);
      await tester.tap(imp);
      await tester.pumpAndSettle();
      expect(find.text('هذا الملف مو نسخة احتياطية من «احسبها صح»'), findsOneWidget);
      expect(find.text('نستبدل بياناتك؟'), findsNothing);
    });

    testWidgets('البلاغات: قائمة ومشاركة', (tester) async {
      final store = InMemoryProgressStore(
        reports: const [Report(id: '1', kind: ReportKind.exercise, lessonId: 'u1l2', questionIndex: 1, note: 'الجواب غلط', date: '2026-12-05T00:00:00')],
      );
      final files = FakeFiles();
      await pumpApp(tester, store, overrides: [backupFilesProvider.overrideWithValue(files)]);
      await openTab(tester, 'الإعدادات');
      final row = find.byKey(const ValueKey('reports-row'));
      await reveal(tester, row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.byType(ReportsScreen), findsOneWidget);
      expect(find.text('الجواب غلط'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('reports-share')));
      await tester.pumpAndSettle();
      expect(files.shared.single.$2, contains('الجواب غلط'));
      await tester.tap(find.byTooltip('احذف البلاغ'));
      await tester.pumpAndSettle();
      expect(store.reports, isEmpty);
    });
  });

  group('بلّغ عن خطأ والأصوات داخل الدرس', () {
    testWidgets('بلاغ على الدرس ثم على تمرين، والصوت يحترم الإعداد', (tester) async {
      final store = InMemoryProgressStore(progress: const Progress(placement: placed));
      final sound = FakeSound();
      await pumpApp(tester, store, overrides: [rawSoundServiceProvider.overrideWithValue(sound)]);
      await tester.tap(find.text('ابدأ درسك'));
      await tester.pumpAndSettle();
      // بلاغ على الدرس
      await tester.tap(find.byTooltip('بلّغ عن خطأ'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('report-note')), 'الشرح ناقص');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('report-send')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 6)); // تختفي رسالة «انحفظ البلاغ»
      await tester.pumpAndSettle();
      expect(store.reports.single.lessonId, 'u1l1');
      expect(store.reports.single.questionIndex, isNull);
      expect(store.reports.single.note, 'الشرح ناقص');
      expect(store.reports.single.kind, ReportKind.lesson);

      // للتمارين
      await toExercises(tester);
      await tester.tap(find.byTooltip('بلّغ عن خطأ'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('report-note')), 'السؤال غلط');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('report-send')));
      await tester.pumpAndSettle();
      expect(store.reports.first.questionIndex, 0);
      expect(store.reports.first.kind, ReportKind.exercise);
      expect(store.reports.length, 2);
    });

    testWidgets('صوت الإجابة الصحيحة يشتغل، ويسكت لو الأصوات مطفية', (tester) async {
      for (final enabled in [true, false]) {
        final store = InMemoryProgressStore(
          progress: const Progress(placement: placed),
          settings: AppSettings(soundEnabled: enabled),
        );
        final sound = FakeSound();
        await pumpApp(tester, store, overrides: [rawSoundServiceProvider.overrideWithValue(sound)]);
        await tester.tap(find.text('ابدأ درسك'));
        await tester.pumpAndSettle();
        await toExercises(tester);
        final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
        final ex = container.read(contentProvider).value!.lesson('u1l1')!.exercises.first;
        await tester.tap(find.byKey(ValueKey('choice-${ex.answerIndex}')));
        await tester.pumpAndSettle();
        expect(sound.played, enabled ? [SoundEffect.correct] : isEmpty);
        expect(store.progress.exerciseCorrect, 1);
        expect(store.progress.dailyExercises['2026-12-06'], 1);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });
}

class EhsibhaAppFinder {
  static final type = AppShell;
}
