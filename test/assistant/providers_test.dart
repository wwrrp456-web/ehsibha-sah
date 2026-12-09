import 'dart:convert';

import 'package:ehsibha_sah/assistant/ai_provider.dart';
import 'package:ehsibha_sah/assistant/api_key_store.dart';
import 'package:ehsibha_sah/assistant/assistant_controller.dart';
import 'package:ehsibha_sah/assistant/gemini_client.dart';
import 'package:ehsibha_sah/assistant/model_router.dart';
import 'package:ehsibha_sah/assistant/other_clients.dart';
import 'package:ehsibha_sah/progress/progress_controller.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response res(Object json, [int status = 200]) =>
    http.Response.bytes(utf8.encode(json is String ? json : jsonEncode(json)), status);

const geminiKey = 'AIzaTEST_not_a_real_key_000000000000000';
const claudeKey = 'sk-ant-api03-TEST-not-real-0000000000';
const openaiKey = 'sk-proj-TEST-not-real-0000000000';

Map<String, dynamic> claudeReply(String t) => {
      'type': 'message',
      'stop_reason': 'end_turn',
      'content': [
        {'type': 'thinking', 'thinking': 'سر'},
        {'type': 'text', 'text': t},
      ],
    };

Map<String, dynamic> openaiReply(String t) => {
      'choices': [
        {
          'message': {'role': 'assistant', 'content': t},
        },
      ],
    };

const history = [GeminiMessage(fromUser: true, text: 'ما فهمت')];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('معرفة الجهة من بداية المفتاح', () {
    test('Gemini بالصيغتين، وClaude قبل OpenAI', () {
      expect(AiProvider.detect('AIzaSyXXXX'), AiProvider.gemini);
      expect(AiProvider.detect('AQ.Ab8RN6'), AiProvider.gemini);
      expect(AiProvider.detect(' sk-ant-api03-x'), AiProvider.claude);
      expect(AiProvider.detect('sk-proj-abc'), AiProvider.openai);
      expect(AiProvider.detect('sk-abc'), AiProvider.openai);
      expect(AiProvider.detect('hello'), isNull);
    });

    test('التخزين: خانة لكل جهة، وGemini على اسمه القديم', () async {
      expect(AiProvider.gemini.storageKey, 'gemini_api_key');
      final s = InMemoryApiKeyStore(geminiKey);
      await s.write(' $claudeKey\n', AiProvider.claude);
      expect(await s.read(), geminiKey);
      expect(await s.read(AiProvider.claude), claudeKey);
      expect((await s.readAll()).keys, [AiProvider.gemini, AiProvider.claude]);
      await s.delete(AiProvider.claude);
      expect(await s.read(AiProvider.claude), isNull);
    });
  });

  group('ClaudeClient', () {
    test('شكل الطلب: x-api-key والإصدار، بدون temperature، والنص بس من الرد', () async {
      late http.Request seen;
      final c = ClaudeClient(MockClient((r) async {
        seen = r;
        return res(claudeReply('تلميح من Claude'));
      }));
      final t = await c.generate(key: claudeKey, model: 'claude-haiku-5-5', systemInstruction: 'نظام', messages: history);
      expect(t, 'تلميح من Claude');
      expect(seen.url.toString(), 'https://api.anthropic.com/v1/messages');
      expect(seen.headers['x-api-key'], claudeKey);
      expect(seen.headers['anthropic-version'], '2023-06-01');
      final body = jsonDecode(seen.body) as Map<String, dynamic>;
      expect(body['model'], 'claude-haiku-5-5');
      expect(body['system'], 'نظام');
      expect(body.containsKey('temperature'), isFalse);
      expect(body['messages'], [
        {'role': 'user', 'content': 'ما فهمت'},
      ]);
    });

    test('الأخطاء', () {
      expect(ClaudeClient.classify(401, '{"error":{"type":"authentication_error"}}'), isA<InvalidKeyFailure>());
      expect(ClaudeClient.classify(429, '{"error":{"type":"rate_limit_error"}}'), isA<MinuteQuotaFailure>());
      expect(ClaudeClient.classify(529, '{"error":{"type":"overloaded_error"}}'), isA<ServerFailure>());
      expect(
        ClaudeClient.classify(400, '{"error":{"message":"Your credit balance is too low to access the Anthropic API."}}'),
        isA<NoCreditFailure>(),
      );
    });

    test('أحدث Haiku من قائمة النماذج', () {
      expect(ClaudeClient.pickModel(['claude-opus-5-5', 'claude-haiku-4-5', 'claude-haiku-5-5', 'claude-haiku-4-5-20251001']),
          'claude-haiku-5-5');
      expect(ClaudeClient.pickModel(['claude-opus-5-5']), isNull);
    });
  });

  group('OpenAiClient', () {
    test('شكل الطلب: Bearer، والتعليمات كرسالة system', () async {
      late http.Request seen;
      final c = OpenAiClient(MockClient((r) async {
        seen = r;
        return res(openaiReply('تلميح من ChatGPT'));
      }));
      final t = await c.generate(key: openaiKey, model: 'gpt-6-luna', systemInstruction: 'نظام', messages: history);
      expect(t, 'تلميح من ChatGPT');
      expect(seen.url.toString(), 'https://api.openai.com/v1/chat/completions');
      expect(seen.headers['authorization'], 'Bearer $openaiKey');
      final body = jsonDecode(seen.body) as Map<String, dynamic>;
      expect(body['model'], 'gpt-6-luna');
      expect((body['messages'] as List).first, {'role': 'system', 'content': 'نظام'});
    });

    test('الأخطاء', () {
      expect(OpenAiClient.classify(401, '{"error":{"code":"invalid_api_key"}}'), isA<InvalidKeyFailure>());
      expect(OpenAiClient.classify(429, '{"error":{"code":"insufficient_quota"}}'), isA<NoCreditFailure>());
      expect(OpenAiClient.classify(429, '{"error":{"code":"rate_limit_exceeded"}}'), isA<MinuteQuotaFailure>());
      expect(OpenAiClient.classify(500, 'x'), isA<ServerFailure>());
    });

    test('أحدث luna من قائمة النماذج', () {
      expect(OpenAiClient.pickModel(['gpt-6-luna', 'gpt-6.1-luna', 'gpt-6.2-sol', 'gpt-6-luna-2026-09-22']), 'gpt-6.1-luna');
    });
  });

  group('التوجيه بين الجهات', () {
    late ProviderContainer c;
    late List<String> hosts;
    tearDown(() => c.dispose());

    ProviderContainer make(Map<AiProvider, String> keys, Future<http.Response> Function(http.Request) handler) {
      hosts = [];
      return ProviderContainer(overrides: [
        progressStoreProvider.overrideWithValue(InMemoryProgressStore()),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 7, 18)),
        apiKeyStoreProvider.overrideWithValue(InMemoryApiKeyStore(null, keys)),
        modelRouterStoreProvider.overrideWithValue(InMemoryModelRouterStore()),
        retryDelaysProvider.overrideWithValue(const [Duration.zero, Duration.zero]),
        httpClientProvider.overrideWithValue(MockClient((r) {
          hosts.add(r.url.host);
          return handler(r);
        })),
      ]);
    }

    Future<AssistantController> ready() async {
      await c.read(contentProvider.future);
      final ctrl = c.read(assistantProvider.notifier);
      ctrl.setContext(const AssistantContext(lessonId: 'u1l2', exerciseIndex: 0));
      return ctrl;
    }

    test('بدون مفتاح Gemini: يروح لـ Claude مباشرة', () async {
      c = make({AiProvider.claude: claudeKey}, (r) async => res(claudeReply('من Claude')));
      final ctrl = await ready();
      await ctrl.send('ما فهمت');
      final s = c.read(assistantProvider);
      expect(s.issue, isNull);
      expect(s.messages.last.text, 'من Claude');
      expect(s.provider, AiProvider.claude);
      expect(hosts, ['api.anthropic.com']);
    });

    test('Gemini أول، ولما تخلص حصته اليوم (الطبقتين) ينتقل لـ ChatGPT مع ملاحظة', () async {
      final quota = jsonEncode({
        'error': {
          'code': 429,
          'status': 'RESOURCE_EXHAUSTED',
          'details': [
            {
              '@type': 'type.googleapis.com/google.rpc.QuotaFailure',
              'violations': [
                {'quotaId': 'GenerateRequestsPerDayPerProjectPerModel-FreeTier'},
              ],
            },
          ],
        },
      });
      c = make({AiProvider.gemini: geminiKey, AiProvider.openai: openaiKey}, (r) async {
        if (r.url.host.contains('googleapis')) return res(quota, 429);
        return res(openaiReply('من ChatGPT'));
      });
      final ctrl = await ready();
      await ctrl.send('ما فهمت');
      final s = c.read(assistantProvider);
      expect(s.messages.last.text, 'من ChatGPT');
      expect(s.provider, AiProvider.openai);
      expect(s.messages.where((m) => m.role == ChatRole.note).last.text, contains('ChatGPT'));
      expect(hosts.where((h) => h.contains('googleapis')).length, 2);

      // الطلب الجاي: Gemini معلّم إنه خلص اليوم، فيروح لـ ChatGPT بدون ما يسأل Google.
      hosts.clear();
      await ctrl.send('وبعدين؟');
      expect(hosts, ['api.openai.com']);
    });

    test('Gemini شغال: الجهة المدفوعة ما تنلمس', () async {
      c = make({AiProvider.gemini: geminiKey, AiProvider.claude: claudeKey}, (r) async => res({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'من Gemini'},
                  ],
                },
              },
            ],
          }));
      final ctrl = await ready();
      await ctrl.send('ما فهمت');
      expect(c.read(assistantProvider).provider, AiProvider.gemini);
      expect(hosts.every((h) => h.contains('googleapis')), isTrue);
    });

    test('رصيد Claude خلص وما فيه غيره: بطاقة الرصيد', () async {
      c = make({AiProvider.claude: claudeKey},
          (r) async => res('{"error":{"message":"Your credit balance is too low"}}', 400));
      final ctrl = await ready();
      await ctrl.send('ما فهمت');
      expect(c.read(assistantProvider).issue, AssistantIssue.noCredit);
    });

    test('ModelRouterState يحفظ نماذج الجهات المدفوعة', () {
      final s = const ModelRouterState().withModels(claude: 'claude-haiku-6', openai: 'gpt-7-luna');
      final back = ModelRouterState.fromJson(s.toJson());
      expect(back.claudeModel, 'claude-haiku-6');
      expect(back.openaiModel, 'gpt-7-luna');
      expect(const ModelRouterState().claudeModel, ClaudeClient.defaultModel);
      expect(const ModelRouterState().openaiModel, OpenAiClient.defaultModel);
    });
  });
}
