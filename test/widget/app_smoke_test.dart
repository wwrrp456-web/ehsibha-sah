import 'package:ehsibha_sah/app.dart';
import 'package:ehsibha_sah/core/theme/app_tokens.dart';
import 'package:ehsibha_sah/progress/models/app_settings.dart';
import 'package:ehsibha_sah/progress/models/progress.dart';
import 'package:ehsibha_sah/progress/progress_controller.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester, InMemoryProgressStore store) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [progressStoreProvider.overrideWithValue(store)],
      child: const EhsibhaApp(),
    ));
    // تحميل المحتوى من الـ assets يحتاج وقت حقيقي (I/O).
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pumpAndSettle();
  }

  testWidgets('التطبيق يفتح RTL بالعربي ويعرض المحتوى والتقدّم', (tester) async {
    final store = InMemoryProgressStore(progress: const Progress(completedLessons: {'u1l1': '2026-12-06'}));
    await pumpApp(tester, store);

    final ctx = tester.element(find.text('احسبها صح'));
    expect(Directionality.of(ctx), TextDirection.rtl);
    expect(Localizations.localeOf(ctx).languageCode, 'ar');
    expect(find.text('6 وحدات'), findsOneWidget);
    expect(find.text('50 دروس'), findsOneWidget);
    expect(find.text('1 دروس مكتملة'), findsOneWidget);
  });

  testWidgets('الوضع الليلي من الإعدادات', (tester) async {
    final store = InMemoryProgressStore(settings: const AppSettings(themeMode: AppThemeMode.dark));
    await pumpApp(tester, store);
    final ctx = tester.element(find.text('احسبها صح'));
    expect(Theme.of(ctx).brightness, Brightness.dark);
    expect(Theme.of(ctx).scaffoldBackgroundColor, AppTokens.dark.background);
  });
}
