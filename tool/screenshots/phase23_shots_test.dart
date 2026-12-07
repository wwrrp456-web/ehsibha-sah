// صور المرحلتين 2 و3 للمراجعة:
//   flutter test tool/screenshots/phase23_shots_test.dart
// الصور تطلع في build/screenshots/.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ehsibha_sah/app.dart';
import 'package:ehsibha_sah/features/interactive/number_line.dart';
import 'package:ehsibha_sah/assistant/api_key_store.dart';
import 'package:ehsibha_sah/assistant/assistant_controller.dart';
import 'package:ehsibha_sah/assistant/model_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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


const _fakeKey = 'AIzaTEST_not_a_real_key_000000000000000';

InMemoryProgressStore _store({AppThemeMode mode = AppThemeMode.light, int done = 0}) => InMemoryProgressStore(
      settings: AppSettings(themeMode: mode),
      progress: Progress(
        completedLessons: {for (var i = 1; i <= done; i++) 'u1l$i': '2026-12-05'},
        placement: const PlacementResult(startUnit: 1, takenOn: '2026-12-02'),
      ),
    );

Future<void> _toCard(WidgetTester t, String label) async {
  for (var i = 0; i < 8 && find.text(label).evaluate().isEmpty; i++) {
    await t.tap(find.text('التالي'));
    await _settle(t);
  }
}

List<Map<String, dynamic>> _quiz() {
  final unit = jsonDecode(File('assets/content/unit1_numbers.json').readAsStringSync()) as Map<String, dynamic>;
  return (unit['unit_test'] as List<dynamic>).cast<Map<String, dynamic>>();
}

Future<void> _answer(WidgetTester t, int correct, {String? shotAt}) async {
  final qs = _quiz();
  for (var i = 0; i < qs.length; i++) {
    final a = qs[i]['answer_index'] as int;
    await t.tap(find.byKey(ValueKey('quiz-choice-${i < correct ? a : (a + 1) % 4}')));
    await _settle(t);
    if (i == 2 && shotAt != null) await _shot(t, shotAt);
    await t.tap(find.text(i == qs.length - 1 ? 'شوف النتيجة' : 'التالي'));
    await _settle(t);
  }
}

Finder _tab(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _fonts();
  });

  for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
    testWidgets('number line ${mode.name}', (t) async {
      await _app(t, _store(mode: mode));
      await t.tap(find.text('ابدأ درسك'));
      await _settle(t);
      await _toCard(t, 'جرّب بنفسك');
      await _shot(t, 'p2-u1l1-numberline-${mode.name}');
    });
  }

  testWidgets('u1l2 clarifications + move', (t) async {
    await _app(t, _store(done: 1));
    await t.tap(find.text('كمّل درسك'));
    await _settle(t);
    await t.tap(find.text('التالي'));
    await _settle(t);
    await _shot(t, 'p2-u1l2-explain-clarify');
    await t.tap(find.text('التالي'));
    await _settle(t);
    await _shot(t, 'p2-u1l2-numberline-move');
  });

  for (final id in ['u2l5', 'u3l7']) {
    testWidgets('mode $id', (t) async {
      await _app(t, _store(),
          home: Scaffold(body: SafeArea(child: Padding(padding: const EdgeInsets.all(20), child: NumberLineInteractive(lessonId: id)))));
      await _shot(t, 'p2-$id-numberline');
    });
  }

  testWidgets('exercise hint + clarification + ask meyar', (t) async {
    await _app(t, _store(done: 1));
    await t.tap(find.text('كمّل درسك'));
    await _settle(t);
    await _toCard(t, 'يلا نتمرّن');
    await t.tap(find.text('يلا نتمرّن'));
    await _settle(t);
    final unit = jsonDecode(File('assets/content/unit1_numbers.json').readAsStringSync()) as Map<String, dynamic>;
    final ex = (((unit['lessons'] as List)[1] as Map)['exercises'] as List).first as Map;
    await t.tap(find.byKey(ValueKey('choice-${((ex['answer_index'] as int) + 1) % 4}')));
    await _settle(t);
    await _shot(t, 'p3-exercise-hint-ask');
  });

  testWidgets('quiz pass + fail', (t) async {
    await _app(t, _store(done: 8));
    await t.tap(find.text('ابدأ اختبار الوحدة'));
    await _settle(t);
    await _answer(t, 7, shotAt: 'p2-quiz-question');
    await _shot(t, 'p2-quiz-pass');
    await t.tap(find.text('يلا للوحدة 2'));
    await _settle(t);
    await _shot(t, 'p2-map-unit2-open');
  });

  for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
    testWidgets('quiz fail ${mode.name}', (t) async {
      await _app(t, _store(done: 8, mode: mode));
      await t.tap(find.text('ابدأ اختبار الوحدة'));
      await _settle(t);
      await _answer(t, 5);
      await _shot(t, 'p2-quiz-fail-${mode.name}');
    });
  }

  testWidgets('assistant states', (t) async {
    await _app(t, _store());
    await t.tap(_tab('معيار'));
    await _settle(t);
    await _shot(t, 'p3-assistant-nokey');
    await t.tap(find.text('جهّز المفتاح خطوة بخطوة'));
    await _settle(t);
    await _shot(t, 'p3-keyguide');
  });

  for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
    testWidgets('assistant chat ${mode.name}', (t) async {
      final client = MockClient((r) async => http.Response.bytes(
          utf8.encode(jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text':
                          'سؤال حلو! تخيّل إنك واقف عند -8 على خط الأعداد (Number Line)، يعني عليك دين 8 ريال.\n**تلميح:** لو جاك 13 ريال، كم خطوة تمشي يمين؟',
                    },
                  ],
                },
              },
            ],
          })),
          200));
      await _app(t, _store(done: 1, mode: mode), key: _fakeKey, client: client);
      await t.tap(find.text('كمّل درسك'));
      await _settle(t);
      await t.tap(find.bySemanticsLabel('اسأل معيار'));
      await _settle(t);
      await t.tap(find.text('اشرح بمثال من الحياة'));
      await _settle(t);
      await _shot(t, 'p3-assistant-chat-${mode.name}');
    });
  }

  testWidgets('assistant offline', (t) async {
    final client = MockClient((r) async => throw const SocketException('offline'));
    await _app(t, _store(done: 1), key: _fakeKey, client: client);
    await t.tap(_tab('معيار'));
    await _settle(t);
    await t.enterText(find.byType(TextField), 'وش الفرق بين -3 و 3؟');
    await t.tap(find.byTooltip('أرسل'));
    await _settle(t);
    await _shot(t, 'p3-assistant-offline');
  });
}
