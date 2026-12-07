import 'package:ehsibha_sah/core/theme/app_tokens.dart';
import 'package:ehsibha_sah/progress/models/app_settings.dart';
import 'package:ehsibha_sah/progress/models/progress.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_app.dart';

void main() {
  testWidgets('متعلّم جديد: الرئيسية بالعربي RTL وتعرض «نبدأ من الصفر؟»', (tester) async {
    await pumpApp(tester, InMemoryProgressStore());
    expect(find.text('مساء الخير!'), findsOneWidget);
    expect(find.text('نبدأ من الصفر؟'), findsOneWidget);
    final ctx = tester.element(find.text('نبدأ من الصفر؟'));
    expect(Directionality.of(ctx), TextDirection.rtl);
    expect(Localizations.localeOf(ctx).languageCode, 'ar');
    // التبويبات الخمس
    for (final t in ['الرئيسية', 'الدروس', 'معيار', 'إحصائياتي', 'الإعدادات']) {
      expect(find.text(t), findsWidgets);
    }
  });

  testWidgets('متعلّم في نص الطريق: «كمّل درسك» على الدرس الصح', (tester) async {
    await pumpApp(
      tester,
      InMemoryProgressStore(
        progress: const Progress(
          completedLessons: {'u1l1': '2026-12-05', 'u1l2': '2026-12-06'},
          placement: PlacementResult(startUnit: 1, takenOn: '2026-12-05'),
          streak: StreakState(current: 2, best: 2, lastActiveDay: '2026-12-06', activeDays: ['2026-12-05', '2026-12-06']),
        ),
      ),
    );
    expect(find.text('كمّل درسك'), findsOneWidget);
    expect(find.text('الوحدة 1 · الأعداد والعمليات · الدرس 3 من 8'), findsOneWidget);
    expect(find.textContaining('خلّصت درس اليوم'), findsOneWidget);
  });

  testWidgets('الوضع الليلي من الإعدادات', (tester) async {
    await pumpApp(tester, InMemoryProgressStore(settings: const AppSettings(themeMode: AppThemeMode.dark)));
    final ctx = tester.element(find.text('نبدأ من الصفر؟'));
    expect(Theme.of(ctx).brightness, Brightness.dark);
    expect(Theme.of(ctx).scaffoldBackgroundColor, AppTokens.dark.background);
  });

  testWidgets('تغيير الوضع الليلي من شاشة الإعدادات يتحفظ', (tester) async {
    final store = InMemoryProgressStore();
    await pumpApp(tester, store);
    await tester.tap(find.text('الإعدادات').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('داكن'));
    await tester.pumpAndSettle();
    expect(store.settings.themeMode, AppThemeMode.dark);
    await tester.tap(find.text('أكبر'));
    await tester.pumpAndSettle();
    expect(store.settings.lessonTextScale, LessonTextScale.xlarge);
  });

  testWidgets('تبويب معيار بدون مفتاح يعرض «خلّني أساعدك!»، والإحصائيات تشتغل', (tester) async {
    await pumpApp(tester, InMemoryProgressStore());
    await tester.tap(find.text('معيار').last);
    await tester.pumpAndSettle();
    expect(find.text('خلّني أساعدك!'), findsOneWidget);
    await tester.tap(find.text('جهّز المفتاح خطوة بخطوة'));
    await tester.pumpAndSettle();
    expect(find.text('3 خطوات وأصير جاهز'), findsOneWidget);
    await tester.tap(find.byTooltip('رجوع'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إحصائياتي').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('درس مكتمل من 50'), findsOneWidget);
  });
}
