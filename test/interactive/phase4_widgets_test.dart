import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:ehsibha_sah/content/models/lesson.dart';
import 'package:ehsibha_sah/core/theme/app_theme.dart';
import 'package:ehsibha_sah/core/widgets/math_text.dart';
import 'package:ehsibha_sah/features/interactive/bar_chart.dart';
import 'package:ehsibha_sah/features/interactive/coordinate_plane.dart';
import 'package:ehsibha_sah/features/interactive/fraction_bar.dart';
import 'package:ehsibha_sah/features/interactive/function_graph.dart';
import 'package:ehsibha_sah/features/interactive/interactive_common.dart';
import 'package:ehsibha_sah/features/interactive/interactive_factory.dart';
import 'package:ehsibha_sah/features/interactive/plane_canvas.dart';
import 'package:ehsibha_sah/features/interactive/probability_spinner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// كل الدروس اللي فيها رسم تفاعلي، من ملفات المحتوى نفسها.
List<(String, InteractiveType)> _interactiveLessons() {
  final out = <(String, InteractiveType)>[];
  final files = Directory('assets/content').listSync().whereType<File>().where((f) => f.path.contains('unit') && f.path.endsWith('.json')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final f in files) {
    final unit = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    for (final l in (unit['lessons'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      final t = InteractiveType.fromJson(l['interactive'], l['id'] as String);
      if (t != null) out.add((l['id'] as String, t));
    }
  }
  return out;
}

Future<void> _pump(WidgetTester tester, Widget child, {bool dark = false, double textScale = 1}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: dark ? AppTheme.dark() : AppTheme.light(),
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: Directionality(textDirection: TextDirection.rtl, child: c!),
    ),
    home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: KeyedSubtree(key: UniqueKey(), child: child))),
  ));
  await tester.pump();
}

String _big(WidgetTester t) => t.widget<MathText>(find.byKey(const ValueKey('ix-big'))).text;
String _sentence(WidgetTester t) => t.widget<MathText>(find.byKey(const ValueKey('ix-sentence'))).text;

Future<void> _tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await tester.pump();
}

void main() {
  final lessons = _interactiveLessons();

  test('المحتوى فيه 36 درس برسم تفاعلي وكل النوع مغطى', () {
    expect(lessons.length, 36);
    expect({for (final l in lessons) l.$2}, InteractiveType.values.toSet());
  });

  for (final dark in [false, true]) {
    testWidgets('كل درس برسم تفاعلي يترسم بدون أخطاء (${dark ? 'داكن' : 'فاتح'})', (tester) async {
      for (final (id, type) in lessons) {
        await _pump(tester, buildInteractive(type, lessonId: id), dark: dark);
        if (type == InteractiveType.numberLine) {
          expect(find.byKey(const ValueKey('nl-readout')), findsOneWidget, reason: id);
        } else {
          expect(find.byType(ReadoutCard), findsOneWidget, reason: id);
          expect(_big(tester), isNotEmpty, reason: id);
          expect(_sentence(tester), isNotEmpty, reason: id);
        }
        expect(tester.takeException(), isNull, reason: id);
      }
    });
  }

  testWidgets('خط كبير (1.5x) ما يكسر التخطيط', (tester) async {
    for (final (id, type) in lessons) {
      await _pump(tester, buildInteractive(type, lessonId: id, textScale: 1.5), textScale: 1.5);
      expect(tester.takeException(), isNull, reason: id);
    }
  });

  testWidgets('شريط الكسور u2l1: زيادة البسط تغيّر العدد الكسري', (tester) async {
    await _pump(tester, buildInteractive(InteractiveType.fractionBar, lessonId: 'u2l1'));
    expect(_big(tester), '11/4 = 2 3/4');
    await _tapVisible(tester, find.byTooltip('أكثر (البسط (فوق))'));
    expect(_big(tester), '12/4 = 3');
  });

  testWidgets('شريط الكسور u2l3: وضع الطرح', (tester) async {
    await _pump(tester, const FractionBarInteractive(lessonId: 'u2l3'));
    expect(_big(tester), '1/2 + 1/3 = 3/6 + 2/6 = 5/6');
    await _tapVisible(tester, find.text('طرح -'));
    expect(_big(tester), '1/2 - 1/3 = 3/6 - 2/6 = 1/6');
  });

  testWidgets('الميزان u3l4: منزلق القيمة يوصل للتعادل', (tester) async {
    await _pump(tester, buildInteractive(InteractiveType.balanceScale, lessonId: 'u3l4'));
    expect(_big(tester), '12 < 50');
    tester.widget<Slider>(find.byType(Slider)).onChanged!(38);
    await tester.pumpAndSettle();
    expect(_big(tester), '50 = 50');
    expect(_sentence(tester), contains('الميزان متعادل'));
    await _tapVisible(tester, find.text('مثال ثاني'));
    expect(find.text('x - 7 = 15'), findsOneWidget);
  });

  testWidgets('المستوى u4l7: سحب النقطة A يغيّر المسافة', (tester) async {
    await _pump(tester, buildInteractive(InteractiveType.coordinatePlane, lessonId: 'u4l7'));
    expect(_big(tester), '√(3² + 4²) = √25 = 5');
    final rect = tester.getRect(find.byType(DragSurface));
    const view = PlaneView(-8, 8, -8, 8);
    final size = rect.size;
    final from = rect.topLeft + view.toScreen(1, 2, size);
    final to = rect.topLeft + view.toScreen(-3, -2, size);
    await tester.dragFrom(from, to - from);
    await tester.pump();
    expect(_big(tester), '√(7² + 8²) = √113 ≈ 10.63');
  });

  testWidgets('المستوى u3l9: النقطة على التقاطع تحقق المعادلتين', (tester) async {
    await _pump(tester, const CoordinatePlaneInteractive(lessonId: 'u3l9'));
    expect(_sentence(tester), contains('✗'));
    final rect = tester.getRect(find.byType(DragSurface));
    final s = CoordinateMath.systems[0];
    final from = rect.topLeft + s.view.toScreen(5, 20, rect.size);
    final to = rect.topLeft + s.view.toScreen(15, 10, rect.size);
    await tester.dragFrom(from, to - from);
    await tester.pump();
    expect(_big(tester), 'q = 15 ، c = 10');
    expect(_sentence(tester), contains('هذا هو الحل'));
  });

  testWidgets('الأعمدة u5l2: نقر عمود يغيّر المتوسط', (tester) async {
    await _pump(tester, buildInteractive(InteractiveType.barChart, lessonId: 'u5l2'));
    expect(_big(tester), '(15 + 20 + 10 + 25 + 30) ÷ 5 = 20');
    final rect = tester.getRect(find.byType(DragSurface));
    final plotW = rect.width - 30 - 12;
    final x = rect.left + 30 + 2.5 * plotW / 5; // العمود الثالث
    final y = rect.top + (230 - 24 - 20 / 40 * (230 - 14 - 24)); // القيمة 20
    await tester.tapAt(Offset(x, y));
    await tester.pump();
    expect(_big(tester), '(15 + 20 + 20 + 25 + 30) ÷ 5 = 22');
  });

  testWidgets('الأعمدة u5l3 و u5l4 و u5l5 تعرض إحصاءها', (tester) async {
    await _pump(tester, const BarChartInteractive(lessonId: 'u5l3'));
    expect(_big(tester), '3, 3, 5, 7, 8, 9');
    expect(_sentence(tester), contains('المنوال 3'));
    await _pump(tester, const BarChartInteractive(lessonId: 'u5l4'));
    expect(_big(tester), '41 - 28 = 13');
    await _pump(tester, const BarChartInteractive(lessonId: 'u5l5'));
    expect(_big(tester), '400 ÷ 1000 × 360° = 144°');
    await _tapVisible(tester, find.text('مواصلات'));
    expect(_big(tester), '200 ÷ 1000 × 360° = 72°');
  });

  testWidgets('القرص الدوّار u5l6: دوّر يضيف رمية بعد الحركة والعدّاد يتجمّع', (tester) async {
    await _pump(tester, ProbabilitySpinnerInteractive(lessonId: 'u5l6', random: math.Random(3)));
    expect(_big(tester), '3/6 = 1/2 = 50%');
    await _tapVisible(tester, find.text('دوّر'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('/1 ≈'), findsNothing); // لسا يدور
    await tester.pump(const Duration(seconds: 3));
    expect(_big(tester), matches(RegExp(r'^[01]/1 ≈ (0|100)%$')));
    await _tapVisible(tester, find.text('10 مرات'));
    expect(_big(tester), contains('/11 ≈'));
    final tally = tester.widget<Text>(find.byKey(const ValueKey('ix-tally'))).data!;
    final sum = RegExp(r': (\d+)').allMatches(tally).map((m) => int.parse(m.group(1)!)).fold<int>(0, (a, b) => a + b);
    expect(sum, 11);
    expect(_sentence(tester), contains('المتوقع 3/6 = 1/2 = 50%'));
    await tester.tap(find.byTooltip('صفّر العدّاد'));
    await tester.pump();
    expect(_big(tester), '3/6 = 1/2 = 50%');
  });

  testWidgets('القرص الدوّار u5l7: قرصين والمتوقع 1/4', (tester) async {
    await _pump(tester, ProbabilitySpinnerInteractive(lessonId: 'u5l7', random: math.Random(5)));
    expect(_big(tester), '1/4 = 25%');
    await _tapVisible(tester, find.text('وحدة على الأقل خضراء'));
    expect(_big(tester), '3/4 = 75%');
    await _tapVisible(tester, find.text('دوّر القرصين'));
    await tester.pump(const Duration(seconds: 3));
    expect(_big(tester), matches(RegExp(r'^[01]/1 ≈ (0|100)%$')));
  });

  testWidgets('منحنى الدالة u6l4: منزلق m يغيّر المعادلة', (tester) async {
    await _pump(tester, const FunctionGraphInteractive(lessonId: 'u6l4'));
    expect(_big(tester), 'y = 2x + 1');
    tester.widget<Slider>(find.byType(Slider).first).onChanged!(3);
    await tester.pump();
    expect(_big(tester), 'y = 3x + 1');
  });

  testWidgets('منحنى الدالة u6l1 و u6l7: القراءة الحيّة', (tester) async {
    await _pump(tester, const FunctionGraphInteractive(lessonId: 'u6l1'));
    expect(_big(tester), 'f(8) = 3 × 8 + 15 = 39');
    await _pump(tester, const FunctionGraphInteractive(lessonId: 'u6l7'));
    expect(_big(tester), '1000 × 1.1³ = 1331');
  });

  testWidgets('المثلث القائم u4l6: وضع إيجاد الضلع', (tester) async {
    await _pump(tester, buildInteractive(InteractiveType.rightTriangle, lessonId: 'u4l6'));
    expect(_big(tester), '3² + 4² = 9 + 16 = 25');
    await _tapVisible(tester, find.text('أوجد ضلع'));
    expect(_big(tester), '5² - 3² = 25 - 9 = 16');
  });

  testWidgets('الزوايا والأشكال: القيم الافتراضية للدروس', (tester) async {
    await _pump(tester, buildInteractive(InteractiveType.angle, lessonId: 'u4l1'));
    expect(_big(tester), '125° + 55° = 180°');
    await _pump(tester, buildInteractive(InteractiveType.angle, lessonId: 'u4l2'));
    expect(_big(tester), '50° + 70° + 60° = 180°');
    await _pump(tester, buildInteractive(InteractiveType.angle, lessonId: 'u4l3'));
    expect(_big(tester), '(6 - 2) × 180° = 720°');
    await _pump(tester, buildInteractive(InteractiveType.shapeArea, lessonId: 'u4l5'));
    expect(_big(tester), 'C = 2 × 3.14 × 35 = 219.8');
    await _pump(tester, buildInteractive(InteractiveType.shapeArea, lessonId: 'u1l6'));
    expect(_big(tester), '√16 = 4');
  });
}
