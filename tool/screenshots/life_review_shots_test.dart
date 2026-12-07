// صور «من حياتك» و«خريطة الدرس» والمراجعة المتباعدة:
//   flutter test tool/screenshots/life_review_shots_test.dart
// الصور تطلع في build/screenshots/.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ehsibha_sah/app.dart';
import 'package:ehsibha_sah/features/life/life_screen.dart';
import 'package:ehsibha_sah/features/review/review_screen.dart';
import 'package:ehsibha_sah/assistant/api_key_store.dart';
import 'package:ehsibha_sah/assistant/assistant_controller.dart';
import 'package:ehsibha_sah/assistant/model_router.dart';
import 'package:http/http.dart' as http;
import 'package:ehsibha_sah/progress/models/app_settings.dart';
import 'package:ehsibha_sah/progress/models/progress.dart';
import 'package:ehsibha_sah/progress/progress_controller.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _key = GlobalKey();

Future<void> _fonts() async {
  final loader = FontLoader('ReadexPro');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    final bytes = File('assets/fonts/ReadexPro-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
  final icons = FontLoader('MaterialIcons');
  final f = File('${Platform.environment['FLUTTER_ROOT'] ?? '/opt/sdk/flutter'}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (f.existsSync()) {
    icons.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
    await icons.load();
  }
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pump(const Duration(milliseconds: 600));
  }
  await t.pumpAndSettle();
  // صور الـ assets تتفك بالـ I/O
  await t.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      final w = e.widget as Image;
      await precacheImage(w.image, e);
    }
  });
  await t.pumpAndSettle();
}

Future<void> _shot(WidgetTester t, String name) async {
  await t.runAsync(() async {
    final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File('build/screenshots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> _app(WidgetTester t, InMemoryProgressStore store, {String? key, http.Client? client, Widget? home}) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: ProviderScope(
      overrides: [
        progressStoreProvider.overrideWithValue(store),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 6, 18)),
        apiKeyStoreProvider.overrideWithValue(InMemoryApiKeyStore(key)),
        modelRouterStoreProvider.overrideWithValue(InMemoryModelRouterStore()),
        if (client != null) httpClientProvider.overrideWithValue(client),
      ],
      child: EhsibhaApp(home: home),
    ),
  ));
  await _settle(t);
}



InMemoryProgressStore _store(AppThemeMode mode) => InMemoryProgressStore(
      settings: AppSettings(themeMode: mode),
      progress: const Progress(
        completedLessons: {'u1l1': '2026-12-04', 'u1l2': '2026-12-05', 'u1l3': '2026-12-05'},
        placement: PlacementResult(startUnit: 1, takenOn: '2026-12-02'),
      ),
    );

Map<String, dynamic> _life(String id) => ((jsonDecode(File('assets/life/unit${id[1]}.json').readAsStringSync())
    as Map<String, dynamic>)['lessons'] as Map<String, dynamic>)[id] as Map<String, dynamic>;

Future<void> _tapText(WidgetTester t, String s) async {
  await t.ensureVisible(find.text(s));
  await _settle(t);
  await t.tap(find.text(s));
  await _settle(t);
}

Future<void> _tapChoice(WidgetTester t, int i) async {
  await t.ensureVisible(find.byKey(ValueKey('choice-$i')));
  await _settle(t);
  await t.tap(find.byKey(ValueKey('choice-$i')));
  await _settle(t);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _fonts();
  });

  for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
    final m = mode.name;
    testWidgets('home + maps $m', (t) async {
      await _app(t, _store(mode));
      await _shot(t, 'lr-home-$m');
      await _tapText(t, 'خرائطي');
      await _shot(t, 'lr-maps-$m');
      await t.tap(find.text('الجمع والطرح مع الأعداد السالبة'));
      await _settle(t);
      await _shot(t, 'lr-maps-sheet-$m');
    });

    testWidgets('life u1l2 $m', (t) async {
      final life = _life('u1l2')['life'] as Map<String, dynamic>;
      final a = [for (final q in (life['questions'] as List).cast<Map<String, dynamic>>()) q['answer_index'] as int];
      await _app(t, _store(mode), home: const LifeScreen(lessonId: 'u1l2', firstTryCorrect: 2, total: 3));
      await _shot(t, 'lr-life-story-$m');
      await _tapText(t, 'يلا نحلّه');
      await _tapChoice(t, (a[0] + 1) % 3);
      await _shot(t, 'lr-life-hint-$m');
      await _tapChoice(t, a[0]);
      await _shot(t, 'lr-life-explain-$m');
      await _tapText(t, 'الخطوة الجاية');
      await _tapChoice(t, a[1]);
      await _tapText(t, 'وش طلع معنا؟');
      await _shot(t, 'lr-life-takeaway-$m');
      await _tapText(t, 'شوف خريطة الدرس');
      await _shot(t, 'lr-complete-$m');
      await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -500));
      await _settle(t);
      await _shot(t, 'lr-complete-scrolled-$m');
    });

    testWidgets('review $m', (t) async {
      await _app(t, _store(mode), home: const ReviewScreen());
      await _shot(t, 'lr-review-q-$m');
      final present = [0, 1, 2, 3].where((i) => find.byKey(ValueKey('choice-$i')).evaluate().isNotEmpty).toList();
      // جرّب خيارين: واحد منهم على الأقل غلط، فتظهر «تذكّر القاعدة» أو الجواب
      await _tapChoice(t, present[0]);
      if (find.text('التالي').evaluate().isEmpty) await _tapChoice(t, present[1]);
      await _shot(t, 'lr-review-wrong-$m');
    });
  }
}
