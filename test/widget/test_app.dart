import 'package:ehsibha_sah/app.dart';
import 'package:ehsibha_sah/progress/progress_controller.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// يشغّل التطبيق كامل بتخزين في الذاكرة وساعة ثابتة، ويستنى تحميل المحتوى.
Future<void> pumpApp(WidgetTester tester, InMemoryProgressStore store, {DateTime? now}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final clock = now ?? DateTime(2026, 12, 6, 18);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      progressStoreProvider.overrideWithValue(store),
      clockProvider.overrideWithValue(() => clock),
    ],
    child: const EhsibhaApp(),
  ));
  await settle(tester);
}

/// تحميل الـ assets (I/O حقيقي) + انتظار الحركات.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pump(const Duration(milliseconds: 500));
  }
  await tester.pumpAndSettle();
}
