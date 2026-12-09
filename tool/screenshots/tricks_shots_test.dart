// صور «صندوق الحيل»:
//   flutter test tool/screenshots/tricks_shots_test.dart
// الصور تطلع في build/screenshots/.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:ehsibha_sah/app.dart';
import 'package:ehsibha_sah/assistant/api_key_store.dart';
import 'package:ehsibha_sah/assistant/assistant_controller.dart';
import 'package:ehsibha_sah/assistant/model_router.dart';
import 'package:ehsibha_sah/features/tricks/challenge_screen.dart';
import 'package:ehsibha_sah/features/tricks/times_grid.dart';
import 'package:ehsibha_sah/features/tricks/trick_screen.dart';
import 'package:ehsibha_sah/features/tricks/tricks_screen.dart';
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
        challengeRandomProvider.overrideWithValue(() => math.Random(3)),
      ],
      child: EhsibhaApp(home: home),
    ),
  ));
  await _settle(t);
}




InMemoryProgressStore _store(AppThemeMode mode, {Map<String, String> done = const {}}) => InMemoryProgressStore(
      settings: AppSettings(themeMode: mode),
      progress: Progress(
        completedLessons: const {'u1l1': '2026-12-04'},
        placement: const PlacementResult(startUnit: 1, takenOn: '2026-12-02'),
        tricksDone: done,
        trickChallengeBest: done.isEmpty ? null : 8,
      ),
    );

List<int> _answers(int i) {
  final t = ((jsonDecode(File('assets/tricks/tricks.json').readAsStringSync()) as Map<String, dynamic>)['tricks'] as List)[i]
      as Map<String, dynamic>;
  return [for (final q in (t['questions'] as List).cast<Map<String, dynamic>>()) q['answer_index'] as int];
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await _settle(t);
  await t.tap(f);
  await _settle(t);
}

Future<void> _tapChoice(WidgetTester t, int i) => _tap(t, find.byKey(ValueKey('choice-$i')));

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _fonts();
  });

  for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
    final m = mode.name;
    testWidgets('lessons tab $m', (t) async {
      await _app(t, _store(mode));
      await t.tap(find.text('الدروس').last);
      await _settle(t);
      await t.drag(find.byType(ListView).first, const Offset(-900, 0));
      await _settle(t);
      await _shot(t, 'tr-lessons-chip-$m');
    });

    testWidgets('hub $m', (t) async {
      await _app(t, _store(mode, done: const {'t1': '2026-12-05', 't2': '2026-12-05', 't4': '2026-12-06'}),
          home: const TricksScreen());
      await _shot(t, 'tr-hub-$m');
      await t.drag(find.byType(ListView).first, const Offset(0, -700));
      await _settle(t);
      await _shot(t, 'tr-hub-scrolled-$m');
      await _app(t, _store(mode, done: const {'t1': '2026-12-05', 't2': '2026-12-05', 't4': '2026-12-06'}),
          home: const TimesGridScreen());
      await _shot(t, 'tr-grid-$m');
    });

    testWidgets('trick t5 $m', (t) async {
      final a = _answers(4);
      await _app(t, _store(mode, done: const {'t2': '2026-12-05'}), home: const TrickScreen(trickId: 't5'));
      await _shot(t, 'tr-trick-intro-$m');
      await _tap(t, find.text('وريني مثال'));
      await _shot(t, 'tr-trick-example-$m');
      await _tap(t, find.text('جرّب بنفسك'));
      await _tapChoice(t, (a[0] + 1) % 4);
      await _shot(t, 'tr-trick-hint-$m');
      await _tapChoice(t, a[0]);
      await _shot(t, 'tr-trick-explain-$m');
      await _tap(t, find.text('السؤال الجاي'));
      await _tapChoice(t, a[1]);
      await _tap(t, find.text('السؤال الجاي'));
      await _tapChoice(t, a[2]);
      await _tap(t, find.text('خلّصت!'));
      await _shot(t, 'tr-trick-done-$m');
    });

    testWidgets('challenge $m', (t) async {
      await _app(t, _store(mode), home: const ChallengeScreen());
      await _shot(t, 'tr-challenge-q-$m');
      await _tapChoice(t, 0);
      await _shot(t, 'tr-challenge-answer-$m');
    });
  }
}
