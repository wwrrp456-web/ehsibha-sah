import 'dart:convert';
import 'dart:io';

import 'package:ehsibha_sah/assistant/api_key_store.dart';
import 'package:ehsibha_sah/assistant/assistant_controller.dart';
import 'package:ehsibha_sah/assistant/gemini_client.dart';
import 'package:ehsibha_sah/assistant/model_router.dart';
import 'package:ehsibha_sah/assistant/system_prompt.dart';
import 'package:ehsibha_sah/content/content_repository.dart';
import 'package:ehsibha_sah/progress/progress_controller.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response ok(String body) => http.Response.bytes(utf8.encode(body), 200);
http.Response err(String body, int status) => http.Response.bytes(utf8.encode(body), status);

const fakeKey = 'AIzaTEST_not_a_real_key_000000000000000';

String reply(String text) => jsonEncode({
      'candidates': [
        {
          'content': {
            'role': 'model',
            'parts': [
              {'text': text},
            ],
          },
        },
      ],
    });

String quota(String id) => jsonEncode({
      'error': {
        'code': 429,
        'status': 'RESOURCE_EXHAUSTED',
        'details': [
          {
            '@type': 'type.googleapis.com/google.rpc.QuotaFailure',
            'violations': [
              {'quotaId': id},
            ],
          },
        ],
      },
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ContentLibrary lib;
  late SystemPrompt prompt;
  setUpAll(() async {
    lib = await ContentRepository(rootBundle).load();
    prompt = await SystemPrompt.load(rootBundle);
  });

  group('تعليمات النظام من دليل المحتوى', () {
    test('تُقرأ من README كما هي وفيها الحقول الخمسة', () {
      expect(prompt.template, startsWith('أنت مدرّس رياضيات صبور'));
      for (final p in SystemPrompt.placeholders) {
        expect(prompt.template, contains(p));
      }
    });

    test('تتعبّى بسياق الدرس الحالي فقط، بدون الجواب الصحيح', () {
      final lesson = lib.lesson('u1l2')!;
      final ex = lesson.exercises[0];
      final filled = prompt.fill(lesson: lesson, exercise: ex, userAnswer: ex.choices[(ex.answerIndex + 1) % ex.choices.length]);
      expect(filled, contains(lesson.titleAr));
      expect(filled, contains(lesson.explanation));
      expect(filled, contains(lesson.steps.first));
      expect(filled, contains(ex.q));
      expect(filled, isNot(contains('{')));
      // ما يرسل دروس ثانية ولا المثال المحلول ولا التلميح.
      expect(filled, isNot(contains(lib.lesson('u1l3')!.titleAr)));
      expect(filled, isNot(contains(ex.hint)));
      expect(filled, isNot(contains('answer_index')));
    });

    test('بدون درس: سياق عام', () {
      final filled = prompt.fill();
      expect(filled, contains('ما فيه درس مفتوح'));
      expect(filled, contains('ما جاوب بعد'));
    });
  });

  group('تصنيف أخطاء Gemini', () {
    test('429 يومي ← DailyQuota، دقيقة ← MinuteQuota', () {
      expect(GeminiClient.classify(429, quota('GenerateRequestsPerDayPerProjectPerModel-FreeTier')), isA<DailyQuotaFailure>());
      expect(GeminiClient.classify(429, quota('GenerateRequestsPerMinutePerProjectPerModel-FreeTier')), isA<MinuteQuotaFailure>());
      expect(GeminiClient.classify(429, '{}'), isA<DailyQuotaFailure>());
    });

    test('مفتاح غلط، نموذج انشال، منطقة، سيرفر', () {
      expect(GeminiClient.classify(400, '{"error":{"message":"API key not valid. Please pass a valid API key.","details":[{"reason":"API_KEY_INVALID"}]}}'),
          isA<InvalidKeyFailure>());
      expect(GeminiClient.classify(403, '{}'), isA<InvalidKeyFailure>());
      expect(GeminiClient.classify(404, '{}'), isA<ModelGoneFailure>());
      expect(GeminiClient.classify(400, '{"error":{"message":"User location is not supported for the API use."}}'),
          isA<RegionFailure>());
      expect(GeminiClient.classify(503, '{}'), isA<ServerFailure>());
    });

    test('ACCESS_TOKEN_TYPE_UNSUPPORTED ← نعيد مرة بـ ?key= ونقبل الرد', () async {
      final urls = <Uri>[];
      final client = GeminiClient(MockClient((r) async {
        urls.add(r.url);
        if (r.headers.containsKey('x-goog-api-key')) {
          return err('{"error":{"code":401,"status":"UNAUTHENTICATED","details":[{"reason":"ACCESS_TOKEN_TYPE_UNSUPPORTED"}]}}', 401);
        }
        return ok(jsonEncode({'models': []}));
      }));
      expect(await client.listModels('AQ.abc_def_ghi_jkl_mno_pqr'), isEmpty);
      expect(urls, hasLength(2));
      expect(urls.last.queryParameters['key'], 'AQ.abc_def_ghi_jkl_mno_pqr');
      expect(urls.last.queryParameters['pageSize'], '1000');
    });

    test('بدون نت ← OfflineFailure', () async {
      final client = GeminiClient(MockClient((_) async => throw const SocketException('no net')));
      expect(client.listModels(fakeKey), throwsA(isA<OfflineFailure>()));
    });

    test('المفتاح يروح في الرأس مو في الرابط', () async {
      late http.Request seen;
      final client = GeminiClient(MockClient((r) async {
        seen = r;
        return ok(reply('تمام'));
      }));
      await client.generate(
        key: fakeKey,
        model: 'gemini-3.8-flash',
        systemInstruction: 's',
        messages: const [GeminiMessage(fromUser: true, text: 'هلا')],
      );
      expect(seen.url.toString(), isNot(contains(fakeKey)));
      expect(seen.headers['x-goog-api-key'], fakeKey);
      expect(seen.url.path, endsWith('/models/gemini-3.8-flash:streamGenerateContent'));
      expect(seen.url.queryParameters['alt'], 'sse');
      final body = jsonDecode(seen.body) as Map<String, dynamic>;
      expect((body['systemInstruction'] as Map)['parts'], isNotEmpty);
    });
  });

  group('اختيار النموذج', () {
    test('أحدث Flash وFlash-Lite ثابتين من models.list (بدون preview)', () {
      final latest = ModelRouterState.pickLatest([
        'gemini-2.5-flash',
        'gemini-3.6-flash',
        'gemini-3.8-flash',
        'gemini-3-flash-preview',
        'gemini-10.1-flash-exp',
        'gemini-3.1-flash-lite',
        'gemini-3.5-flash-lite',
        'gemini-2.5-pro',
      ]);
      expect(latest.flash, 'gemini-3.8-flash');
      expect(latest.lite, 'gemini-3.5-flash-lite');
    });

    test('يوم الحصة بتوقيت المحيط الهادي', () {
      // 06:00 UTC = 22:00 PST من اليوم اللي قبله.
      expect(ModelRouterState.quotaDay(DateTime.utc(2026, 12, 7, 6)), '2026-12-06');
      expect(ModelRouterState.quotaDay(DateTime.utc(2026, 12, 7, 9)), '2026-12-07');
    });

    test('الطبقة اللي خلصت ترجع في اليوم الجديد', () {
      final s = const ModelRouterState().markExhausted(ModelTier.flash, '2026-12-06');
      expect(s.available('2026-12-06'), [ModelTier.lite]);
      expect(s.available('2026-12-07'), [ModelTier.flash, ModelTier.lite]);
    });

    test('إخفاء المفتاح', () {
      expect(ApiKeyStore.mask(fakeKey), 'AIza••••0000');
      expect(ApiKeyStore.looksLikeKey(fakeKey), isTrue);
      expect(ApiKeyStore.looksLikeKey('hello'), isFalse);
      const aq = 'AQ.Ab8RN6I6L_nTlH13_tiwKQXjZLuyzLhb7UlSyznmwEIGYH-dqbcA';
      expect(ApiKeyStore.looksLikeKey(aq), isTrue);
      expect(ApiKeyStore.clean(' "$aq"\n'), aq);
      expect(ApiKeyStore.mask(aq), 'AQ.A••••qbcA');
    });
  });

  group('المحادثة: Flash ← Flash-Lite', () {
    late List<String> models;
    late ProviderContainer c;
    late InMemoryModelRouterStore routes;
    late DateTime now;

    ProviderContainer make(Future<http.Response> Function(http.Request) handler, {String? key = fakeKey}) {
      routes = InMemoryModelRouterStore();
      models = [];
      return ProviderContainer(overrides: [
        progressStoreProvider.overrideWithValue(InMemoryProgressStore()),
        clockProvider.overrideWithValue(() => now),
        apiKeyStoreProvider.overrideWithValue(InMemoryApiKeyStore(key)),
        modelRouterStoreProvider.overrideWithValue(routes),
        retryDelaysProvider.overrideWithValue(const [Duration.zero, Duration.zero]),
        httpClientProvider.overrideWithValue(MockClient((r) {
          models.add(r.url.pathSegments.last.split(':').first);
          return handler(r);
        })),
      ]);
    }

    setUp(() => now = DateTime.utc(2026, 12, 6, 18));
    tearDown(() => c.dispose());

    Future<AssistantController> ready() async {
      await c.read(contentProvider.future);
      final ctrl = c.read(assistantProvider.notifier);
      ctrl.setContext(const AssistantContext(lessonId: 'u1l2', exerciseIndex: 0, userAnswer: '2'));
      return ctrl;
    }

    test('الرد العادي من Flash', () async {
      c = make((r) async => ok(reply('**تلميح:** فكّر في الدين.')));
      final ctrl = await ready();
      await ctrl.send('ما فهمت');
      final s = c.read(assistantProvider);
      expect(s.issue, isNull);
      expect(s.messages.last.role, ChatRole.meyar);
      expect(s.messages.last.text, 'تلميح: فكّر في الدين.');
      expect(models, ['gemini-3.8-flash']);
      expect(s.tier, ModelTier.flash);
    });

    test('429 يومي على Flash ← نفس الطلب على Flash-Lite، والطلب الجاي على Lite مباشرة', () async {
      c = make((r) async => r.url.path.contains('3.8-flash:')
          ? err(quota('GenerateRequestsPerDayPerProjectPerModel-FreeTier'), 429)
          : ok(reply('رد من لايت')));
      final ctrl = await ready();
      await ctrl.send('سؤال 1');
      final s = c.read(assistantProvider);
      expect(s.messages.last.text, 'رد من لايت');
      expect(s.messages.any((m) => m.role == ChatRole.note), isTrue);
      expect(s.tier, ModelTier.lite);
      expect(models, ['gemini-3.8-flash', 'gemini-3.5-flash-lite']);

      models.clear();
      await ctrl.send('سؤال 2');
      expect(models, ['gemini-3.5-flash-lite']);

      // اليوم الجاي: Flash يرجع.
      now = now.add(const Duration(days: 1));
      models.clear();
      await ctrl.send('سؤال 3');
      expect(models.first, 'gemini-3.8-flash');
    });

    test('الحدين خلصوا ← رسالة الحد', () async {
      c = make((r) async => err(quota('PerDay'), 429));
      final ctrl = await ready();
      await ctrl.send('سؤال');
      expect(c.read(assistantProvider).issue, AssistantIssue.limit);
      models.clear();
      await ctrl.send('مرة ثانية');
      expect(models, isEmpty, reason: 'ما نرسل طلبات وحن عارفين إن الحد خالص');
      expect(c.read(assistantProvider).issue, AssistantIssue.limit);
    });

    test('حد الدقيقة ← «استنى دقيقة» بدون تبديل', () async {
      c = make((r) async => err(quota('GenerateRequestsPerMinutePerProjectPerModel'), 429));
      final ctrl = await ready();
      await ctrl.send('سؤال');
      expect(c.read(assistantProvider).issue, AssistantIssue.minute);
      expect(routes.state.flashExhaustedDay, isNull);
    });

    test('بدون نت ← بطاقة «ما فيه إنترنت»، وإعادة المحاولة تشتغل', () async {
      var online = false;
      c = make((r) async {
        if (!online) throw const SocketException('offline');
        return ok(reply('رجع النت'));
      });
      final ctrl = await ready();
      await ctrl.send('سؤال');
      expect(c.read(assistantProvider).issue, AssistantIssue.offline);
      online = true;
      await ctrl.retry();
      expect(c.read(assistantProvider).issue, isNull);
      expect(c.read(assistantProvider).messages.last.text, 'رجع النت');
    });

    test('النموذج انشال (404) ← يسأل عن أحدث نموذج ويعيد', () async {
      c = make((r) async {
        if (r.url.path.endsWith('/models')) {
          return http.Response(
              jsonEncode({
                'models': [
                  {'name': 'models/gemini-4.0-flash', 'supportedGenerationMethods': ['generateContent']},
                  {'name': 'models/gemini-4.0-flash-lite', 'supportedGenerationMethods': ['generateContent']},
                ],
              }),
              200);
        }
        if (r.url.path.contains('gemini-3.8-flash')) return http.Response('{}', 404);
        return ok(reply('من النموذج الجديد'));
      });
      final ctrl = await ready();
      await ctrl.send('سؤال');
      expect(c.read(assistantProvider).messages.last.text, 'من النموذج الجديد');
      expect(routes.state.flashModel, 'gemini-4.0-flash');
    });

    test('المحادثة المرسلة تبدأ برسالة المتعلّم (الترحيب المحلي ما يُرسل)', () async {
      late Map<String, dynamic> body;
      c = make((r) async {
        body = jsonDecode(r.body) as Map<String, dynamic>;
        return ok(reply('أوكي'));
      });
      final ctrl = await ready();
      await ctrl.send('سؤالي');
      final contents = body['contents'] as List;
      expect(contents.length, 1);
      expect((contents.first as Map)['role'], 'user');
      final sys = (((body['systemInstruction'] as Map)['parts'] as List).first as Map)['text'] as String;
      expect(sys, contains(lib.lesson('u1l2')!.titleAr));
      expect(sys, contains('إجابة المتعلّم: 2'));
    });
  });
}
