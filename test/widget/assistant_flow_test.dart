import 'dart:convert';
import 'dart:io';

import 'package:ehsibha_sah/assistant/ai_provider.dart';
import 'package:ehsibha_sah/assistant/api_key_store.dart';
import 'package:ehsibha_sah/progress/models/progress.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'test_app.dart';

const fakeKey = 'AIzaTEST_not_a_real_key_000000000000000';

http.Response ok(Object json) => http.Response.bytes(utf8.encode(jsonEncode(json)), 200);

Map<String, dynamic> reply(String t) => {
      'candidates': [
        {
          'content': {
            'parts': [
              {'text': t},
            ],
          },
        },
      ],
    };

InMemoryProgressStore started() => InMemoryProgressStore(
      progress: const Progress(placement: PlacementResult(startUnit: 1, takenOn: '2026-12-06')),
    );

void main() {
  testWidgets('من التمرين: بعد الخطأ «اسأل معيار خطوة بخطوة» يرسل السياق ويظهر التلميح', (tester) async {
    final sent = <Map<String, dynamic>>[];
    final client = MockClient((r) async {
      sent.add(jsonDecode(r.body) as Map<String, dynamic>);
      return ok(reply('فكّر: لو عندك دين 8 وجاك 13 ريال، كم يبقى معك؟'));
    });
    await pumpApp(tester, started(), keys: InMemoryApiKeyStore(fakeKey), httpClient: client);

    await tester.tap(find.text('ابدأ درسك'));
    await settle(tester);
    for (var i = 0; i < 10 && find.text('يلا نتمرّن').evaluate().isEmpty; i++) {
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('يلا نتمرّن'));
    await settle(tester);

    final unit = jsonDecode(File('assets/content/unit1_numbers.json').readAsStringSync()) as Map<String, dynamic>;
    final ex = ((unit['lessons'] as List).first as Map)['exercises'][0] as Map;
    final wrong = ((ex['answer_index'] as int) + 1) % 4;
    await tester.tap(find.byKey(ValueKey('choice-$wrong')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('اسأل معيار خطوة بخطوة'));
    await tester.tap(find.text('اسأل معيار خطوة بخطوة'));
    await pumpUntilFound(tester, find.textContaining('دين', findRichText: true));

    expect(find.textContaining('أسأل عن: '), findsOneWidget);
    expect(find.textContaining('دين', findRichText: true), findsWidgets);
    expect(sent, hasLength(1));
    final sys = (((sent.first['systemInstruction'] as Map)['parts'] as List).first as Map)['text'] as String;
    expect(sys, contains('الأعداد الصحيحة وخط الأعداد'));
    expect(sys, contains(ex['q'] as String));
    expect(sys, contains('إجابة المتعلّم: ${(ex['choices'] as List)[wrong]}'));
  });

  testWidgets('بدون نت: بطاقة «ما فيه إنترنت»', (tester) async {
    final client = MockClient((r) async => throw const SocketException('offline'));
    await pumpApp(tester, started(), keys: InMemoryApiKeyStore(fakeKey), httpClient: client);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('معيار')));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'وش يعني عدد صحيح؟');
    await tester.tap(find.byTooltip('أرسل'));
    await pumpABit(tester);
    final card = find.byKey(const ValueKey('issue-offline'), skipOffstage: false);
    await pumpUntilFound(tester, card);
    await tester.ensureVisible(card);
    expect(find.descendant(of: card, matching: find.textContaining('إنترنت')), findsOneWidget);
    expect(find.text('غير متصل'), findsOneWidget);
  });

  testWidgets('الشاشة الإرشادية: لصق ← اختبار ← حفظ مخفي', (tester) async {
    final keys = InMemoryApiKeyStore();
    final client = MockClient((r) async => ok({
          'models': [
            {'name': 'models/gemini-3.8-flash', 'supportedGenerationMethods': ['generateContent']},
            {'name': 'models/gemini-3.5-flash-lite', 'supportedGenerationMethods': ['generateContent']},
          ],
        }));
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') return {'text': fakeKey};
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await pumpApp(tester, started(), keys: keys, httpClient: client);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('الإعدادات')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('مفاتيح المساعد', skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مفاتيح المساعد'));
    await tester.pumpAndSettle();

    // فاضي ← رسالة بدون اتصال.
    await tester.tap(find.text('اختبر المفتاح'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('key-error')), findsOneWidget);

    await tester.tap(find.text('لصق'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اختبر المفتاح'));
    await pumpUntilFound(tester, find.byKey(const ValueKey('masked-key')));
    expect(await keys.read(), fakeKey);
    expect(find.text('AIza••••0000'), findsOneWidget);
    expect(find.text(fakeKey), findsNothing);
  });

  testWidgets('مفتاح غلط: رسالة واضحة وما ينحفظ', (tester) async {
    final keys = InMemoryApiKeyStore();
    final client = MockClient((r) async => http.Response.bytes(
        utf8.encode('{"error":{"code":400,"message":"API key not valid.","details":[{"reason":"API_KEY_INVALID"}]}}'), 400));
    await pumpApp(tester, started(), keys: keys, httpClient: client);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('الإعدادات')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('مفاتيح المساعد', skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مفاتيح المساعد'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('key-field')), fakeKey);
    await tester.tap(find.text('اختبر المفتاح'));
    await pumpUntilFound(tester, find.byKey(const ValueKey('key-error')));
    expect(find.text('المفتاح مو صحيح. تأكد إنك نسخته كامل من AI Studio.'), findsOneWidget);
    expect(await keys.read(), isNull);
  });

  testWidgets('مفتاح بالشكل الجديد AQ. (53 حرف) ينقبل وينحفظ بعد الاختبار الحقيقي', (tester) async {
    const aqKey = 'AQ.Ab8RN6I6L_nTlH13_tiwKQXjZLuyzLhb7UlSyznmwEIGYH-dqbcA';
    final keys = InMemoryApiKeyStore();
    final seen = <http.Request>[];
    final client = MockClient((r) async {
      seen.add(r);
      return ok({
        'models': [
          {'name': 'models/gemini-3.8-flash', 'supportedGenerationMethods': ['generateContent']},
        ],
      });
    });
    await pumpApp(tester, started(), keys: keys, httpClient: client);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('الإعدادات')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('مفاتيح المساعد', skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مفاتيح المساعد'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('key-field')), ' $aqKey\n');
    await tester.tap(find.text('اختبر المفتاح'));
    await pumpUntilFound(tester, find.byKey(const ValueKey('masked-key')));
    expect(seen, isNotEmpty, reason: 'لازم يتصل بـ Google بدل ما يرفض الشكل');
    expect(seen.first.headers['x-goog-api-key'], aqKey);
    expect(await keys.read(), aqKey);
    expect(find.byKey(const ValueKey('key-error')), findsNothing);
  });

  testWidgets('شكل غريب: تنبيه بس، والاختبار الحقيقي يصير', (tester) async {
    final keys = InMemoryApiKeyStore();
    var calls = 0;
    final client = MockClient((r) async {
      calls++;
      return http.Response.bytes(utf8.encode('{"error":{"code":400,"message":"API key not valid.","details":[{"reason":"API_KEY_INVALID"}]}}'), 400);
    });
    await pumpApp(tester, started(), keys: keys, httpClient: client);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('الإعدادات')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('مفاتيح المساعد', skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مفاتيح المساعد'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('key-field')), 'hello');
    await tester.tap(find.text('اختبر المفتاح'));
    await pumpUntilFound(tester, find.byKey(const ValueKey('key-error')));
    expect(calls, greaterThan(0));
    expect(await keys.read(), isNull);
  });

  testWidgets('مفتاح Claude: يتعرّف عليه من بدايته، ويختبره عند Anthropic، وينحفظ في خانته', (tester) async {
    const claudeKey = 'sk-ant-api03-TEST-not-real-0000000000';
    final keys = InMemoryApiKeyStore();
    final seen = <http.Request>[];
    final client = MockClient((r) async {
      seen.add(r);
      return ok({
        'data': [
          {'id': 'claude-haiku-5-5', 'type': 'model'},
          {'id': 'claude-opus-5-5', 'type': 'model'},
        ],
      });
    });
    await pumpApp(tester, started(), keys: keys, httpClient: client);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('الإعدادات')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('مفاتيح المساعد', skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مفاتيح المساعد'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('other-providers'), skipOffstage: false), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('key-field')), claudeKey);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('key-detected')), findsOneWidget);
    await tester.tap(find.text('اختبر المفتاح'));
    await pumpUntilFound(tester, find.byKey(const ValueKey('masked-key-claude')));
    expect(seen.single.url.host, 'api.anthropic.com');
    expect(seen.single.headers['x-api-key'], claudeKey);
    expect(await keys.read(AiProvider.claude), claudeKey);
    expect(await keys.read(), isNull);
  });

  testWidgets('مفتاح ما نعرف نوعه: تظهر خيارات الجهة', (tester) async {
    await pumpApp(tester, started(), httpClient: MockClient((r) async => ok({})));
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('الإعدادات')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('مفاتيح المساعد', skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مفاتيح المساعد'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('key-field')), 'xyz-123');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pick-claude')), findsOneWidget);
    expect(find.byKey(const ValueKey('pick-openai')), findsOneWidget);
  });
}
