import 'package:ehsibha_sah/app.dart';
import 'package:ehsibha_sah/assistant/api_key_store.dart';
import 'package:ehsibha_sah/assistant/assistant_controller.dart';
import 'package:ehsibha_sah/assistant/model_router.dart';
import 'package:http/http.dart' as http;
import 'package:ehsibha_sah/progress/progress_controller.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// يشغّل التطبيق كامل بتخزين في الذاكرة وساعة ثابتة، ويستنى تحميل المحتوى.
Future<void> pumpApp(
  WidgetTester tester,
  InMemoryProgressStore store, {
  DateTime? now,
  ApiKeyStore? keys,
  ModelRouterStore? models,
  http.Client? httpClient,
  Widget? home,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final clock = now ?? DateTime(2026, 12, 6, 18);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      progressStoreProvider.overrideWithValue(store),
      clockProvider.overrideWithValue(() => clock),
      apiKeyStoreProvider.overrideWithValue(keys ?? InMemoryApiKeyStore()),
      modelRouterStoreProvider.overrideWithValue(models ?? InMemoryModelRouterStore()),
      if (httpClient != null) httpClientProvider.overrideWithValue(httpClient),
      retryDelaysProvider.overrideWithValue(const [Duration.zero, Duration.zero]),
      ...overrides,
    ],
    child: EhsibhaApp(home: home),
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

/// ودجت لحاله داخل ثيم التطبيق (عربي RTL).
Future<void> pumpWidgetInTheme(WidgetTester tester, Widget child) => pumpApp(
      tester,
      InMemoryProgressStore(),
      home: Scaffold(body: SafeArea(child: Padding(padding: const EdgeInsets.all(16), child: child))),
    );

/// مثل settle بس بدون pumpAndSettle (فيه مؤشرات تحميل تدور).
Future<void> pumpABit(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 200));
  }
}

/// يضخ إطارات لين يظهر [finder] (للردود اللي تجي من شبكة وهمية).
Future<void> pumpUntilFound(WidgetTester tester, Finder finder, {int tries = 40}) async {
  for (var i = 0; i < tries && finder.evaluate().isEmpty; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}
