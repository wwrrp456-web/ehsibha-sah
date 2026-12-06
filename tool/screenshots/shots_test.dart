// يصوّر شاشات التطبيق للمراجعة (مو جزء من الاختبارات العادية):
//   flutter test tool/screenshots/shots_test.dart
// الصور تطلع في build/screenshots/.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ehsibha_sah/app.dart';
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

Future<void> _app(WidgetTester t, InMemoryProgressStore store) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: ProviderScope(
      overrides: [
        progressStoreProvider.overrideWithValue(store),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 6, 18)),
      ],
      child: const EhsibhaApp(),
    ),
  ));
  await _settle(t);
}

InMemoryProgressStore _mid({AppThemeMode mode = AppThemeMode.light}) => InMemoryProgressStore(
      settings: AppSettings(themeMode: mode),
      progress: const Progress(
        completedLessons: {'u1l1': '2026-12-02', 'u1l2': '2026-12-03', 'u1l3': '2026-12-04', 'u1l4': '2026-12-05'},
        placement: PlacementResult(startUnit: 1, takenOn: '2026-12-02'),
        streak: StreakState(current: 4, best: 4, lastActiveDay: '2026-12-05', activeDays: ['2026-12-02', '2026-12-03', '2026-12-04', '2026-12-05']),
      ),
    );

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _fonts();
  });

  for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
    testWidgets('shots ${mode.name}', (t) async {
      await _app(t, _mid(mode: mode));
      await _shot(t, '01-home-${mode.name}');
      await t.tap(find.text('الدروس').last);
      await _settle(t);
      await _shot(t, '02-map-${mode.name}');
      await t.tap(find.text('الرئيسية').last);
      await _settle(t);
      await t.tap(find.text('كمّل درسك'));
      await _settle(t);
      await _shot(t, '03-lesson-1-${mode.name}');
      for (var i = 2; i <= 7; i++) {
        await t.tap(find.text('التالي'));
        await _settle(t);
        if (i == 2 || i == 5) await _shot(t, '03-lesson-$i-${mode.name}');
        if (find.text('يلا نتمرّن').evaluate().isNotEmpty) break;
      }
      await t.tap(find.text('يلا نتمرّن'));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('choice-0')));
      await _settle(t);
      await _shot(t, '04-exercise-${mode.name}');
      await t.tap(find.text('الإعدادات').evaluate().isEmpty ? find.byTooltip('إغلاق') : find.text('الإعدادات'));
      await _settle(t);
    });
  }

  testWidgets('shots settings + done', (t) async {
    await _app(t, _mid());
    await t.tap(find.text('الإعدادات').last);
    await _settle(t);
    await _shot(t, '08-settings-light');
    await t.tap(find.text('الرئيسية').last);
    await _settle(t);
    await t.tap(find.text('كمّل درسك'));
    await _settle(t);
    while (find.text('يلا نتمرّن').evaluate().isEmpty) {
      await t.tap(find.text('التالي'));
      await _settle(t);
    }
    await t.tap(find.text('يلا نتمرّن'));
    await _settle(t);
    final unit = jsonDecode(File('assets/content/unit1_numbers.json').readAsStringSync()) as Map<String, dynamic>;
    final ex = ((unit['lessons'] as List<dynamic>)[4] as Map<String, dynamic>)['exercises'] as List<dynamic>;
    for (var i = 0; i < ex.length; i++) {
      await t.tap(find.byKey(ValueKey('choice-${(ex[i] as Map<String, dynamic>)['answer_index']}')));
      await _settle(t);
      if (i == 0) await _shot(t, '04-exercise-correct-light');
      await t.tap(find.text(i == ex.length - 1 ? 'خلّص الدرس' : 'التالي'));
      await _settle(t);
    }
    await _shot(t, '05-done-light');
  });
}
