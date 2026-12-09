import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ehsibha_sah/assistant/api_key_store.dart';
import 'package:ehsibha_sah/assistant/assistant_controller.dart';
import 'package:ehsibha_sah/assistant/gemini_client.dart';
import 'package:ehsibha_sah/assistant/model_router.dart';
import 'package:ehsibha_sah/progress/progress_controller.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const fakeKey = 'AIzaTEST_not_a_real_key_000000000000000';

String chunk(String text) => 'data: ${jsonEncode({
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
    })}\n\n';

http.StreamedResponse sse(List<String> pieces, {Object? errorAfter}) {
  final ctrl = StreamController<List<int>>();
  () async {
    for (final p in pieces) {
      ctrl.add(utf8.encode(chunk(p)));
      await Future<void>.delayed(Duration.zero);
    }
    if (errorAfter != null) ctrl.addError(errorAfter);
    await ctrl.close();
  }();
  return http.StreamedResponse(ctrl.stream, 200);
}

const msgs = [GeminiMessage(fromUser: true, text: 'هلا')];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('البث (streaming)', () {
    test('يجمع القطع ويبلّغ بالنص أول بأول', () async {
      final client = GeminiClient(MockClient.streaming((r, _) async => sse(['فكّر ', 'في ', 'الدين.'])));
      final seen = <String>[];
      final out = await client.generate(
          key: fakeKey, model: 'gemini-3.8-flash', systemInstruction: 's', messages: msgs, onPartial: seen.add);
      expect(out, 'فكّر في الدين.');
      expect(seen, ['فكّر ', 'فكّر في ', 'فكّر في الدين.']);
    });

    test('يطلب تفكير قليل (أسرع)', () async {
      late Map<String, dynamic> body;
      final client = GeminiClient(MockClient.streaming((r, b) async {
        body = jsonDecode(await utf8.decodeStream(b)) as Map<String, dynamic>;
        return sse(['تمام']);
      }));
      await client.generate(key: fakeKey, model: 'gemini-3.8-flash', systemInstruction: 's', messages: msgs);
      expect((body['generationConfig'] as Map)['thinkingConfig'], {'thinkingLevel': 'low'});
    });

    test('نموذج يرفض thinkingLevel ← يعيد بدونه', () async {
      final bodies = <Map<String, dynamic>>[];
      final client = GeminiClient(MockClient.streaming((r, b) async {
        final body = jsonDecode(await utf8.decodeStream(b)) as Map<String, dynamic>;
        bodies.add(body);
        if ((body['generationConfig'] as Map).containsKey('thinkingConfig')) {
          return http.StreamedResponse(
              Stream.value(utf8.encode('{"error":{"code":400,"message":"Thinking level is not supported for this model."}}')),
              400);
        }
        return sse(['تمام']);
      }));
      expect(await client.generate(key: fakeKey, model: 'old-model-x', systemInstruction: 's', messages: msgs), 'تمام');
      expect(bodies, hasLength(2));
    });

    test('الرد انقطع في النص ← WeakNetworkFailure', () async {
      final client = GeminiClient(MockClient.streaming(
          (r, _) async => sse(['بداية الرد'], errorAfter: const SocketException('Connection reset by peer'))));
      expect(client.generate(key: fakeKey, model: 'gemini-3.8-flash', systemInstruction: 's', messages: msgs),
          throwsA(isA<WeakNetworkFailure>()));
    });

    test('الرد وقف يوصل (سكوت طويل) ← WeakNetworkFailure', () async {
      final client = GeminiClient(
        MockClient.streaming((r, _) async {
          final ctrl = StreamController<List<int>>();
          ctrl.add(utf8.encode(chunk('بداية')));
          return http.StreamedResponse(ctrl.stream, 200); // ما يكمل أبداً
        }),
        idleTimeout: const Duration(milliseconds: 50),
      );
      expect(client.generate(key: fakeKey, model: 'gemini-3.8-flash', systemInstruction: 's', messages: msgs),
          throwsA(isA<WeakNetworkFailure>()));
    });

    test('ما بدأ الرد خلال المهلة ← WeakNetworkFailure', () async {
      final client = GeminiClient(
        MockClient.streaming((r, _) => Completer<http.StreamedResponse>().future),
        firstByteTimeout: const Duration(milliseconds: 50),
      );
      expect(client.generate(key: fakeKey, model: 'gemini-3.8-flash', systemInstruction: 's', messages: msgs),
          throwsA(isA<WeakNetworkFailure>()));
    });
  });

  group('معيار على النت الضعيف', () {
    late ProviderContainer c;
    tearDown(() => c.dispose());

    ProviderContainer make(Future<http.StreamedResponse> Function(int call) handler) {
      var calls = 0;
      return ProviderContainer(overrides: [
        progressStoreProvider.overrideWithValue(InMemoryProgressStore()),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 9, 18)),
        apiKeyStoreProvider.overrideWithValue(InMemoryApiKeyStore(fakeKey)),
        modelRouterStoreProvider.overrideWithValue(InMemoryModelRouterStore()),
        retryDelaysProvider.overrideWithValue(const [Duration.zero, Duration.zero]),
        geminiClientProvider.overrideWithValue(GeminiClient(
          MockClient.streaming((r, _) => handler(++calls)),
          firstByteTimeout: const Duration(milliseconds: 50),
          idleTimeout: const Duration(milliseconds: 50),
        )),
      ]);
    }

    test('فشل مرتين ثم نجح ← الرد يوصل بدون أي رسالة خطأ', () async {
      var calls = 0;
      c = make((n) async {
        calls = n;
        if (n < 3) throw const SocketException('Network is unreachable');
        return sse(['وصل ', 'الرد']);
      });
      final ctrl = c.read(assistantProvider.notifier);
      await ctrl.send('سؤال');
      final s = c.read(assistantProvider);
      expect(calls, 3);
      expect(s.issue, isNull);
      expect(s.messages.last.text, 'وصل الرد');
      expect(s.partial, isEmpty);
      expect(s.attempt, 1);
    });

    test('يعرض رقم المحاولة وهو يعيد', () async {
      final attempts = <int>[];
      c = make((n) async {
        if (n == 1) throw const SocketException('reset');
        return sse(['تمام']);
      });
      c.listen(assistantProvider.select((s) => s.attempt), (_, a) => attempts.add(a));
      await c.read(assistantProvider.notifier).send('سؤال');
      expect(attempts, contains(2));
      expect(c.read(assistantProvider).attempt, 1);
    });

    test('كل المحاولات طوّلت ← بطاقة «النت ضعيف» والسؤال محفوظ، والإعادة تشتغل', () async {
      var good = false;
      var calls = 0;
      c = make((n) {
        calls = n;
        if (good) return Future.value(sse(['رجع']));
        return Completer<http.StreamedResponse>().future; // ما يرد أبداً
      });
      final ctrl = c.read(assistantProvider.notifier);
      await ctrl.send('كم 3 + 4؟');
      var s = c.read(assistantProvider);
      expect(calls, 3, reason: '3 محاولات قبل الرسالة');
      expect(s.issue, AssistantIssue.weak);
      expect(s.thinking, isFalse);
      expect(s.messages.last.role, ChatRole.user);
      expect(s.messages.last.text, 'كم 3 + 4؟');

      good = true;
      await ctrl.retry();
      s = c.read(assistantProvider);
      expect(s.issue, isNull);
      expect(s.messages.last.text, 'رجع');
      expect(s.messages.where((m) => m.text == 'كم 3 + 4؟'), hasLength(1));
    });

    test('المفتاح الغلط ما يتعاد (مو مشكلة نت)', () async {
      var calls = 0;
      c = make((n) async {
        calls = n;
        return http.StreamedResponse(Stream.value(utf8.encode('{"error":{"message":"API key not valid"}}')), 400);
      });
      await c.read(assistantProvider.notifier).send('سؤال');
      expect(calls, 1);
      expect(c.read(assistantProvider).issue, AssistantIssue.invalidKey);
    });
  });
}
