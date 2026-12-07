import 'dart:convert';

import 'package:http/http.dart' as http;

import 'gemini_client.dart';

/// الواجهة المشتركة للجهات المدفوعة الاختيارية (Claude وChatGPT).
/// نفس رسائل المحادثة ونفس تعليمات النظام اللي تروح لـ Gemini: سياق الدرس الحالي فقط.
abstract class PaidChatClient {
  /// أسماء النماذج المتاحة للمفتاح. نستخدمها لاختبار المفتاح (ما تستهلك رصيد).
  Future<List<String>> listModels(String key);

  Future<String> generate({
    required String key,
    required String model,
    required String systemInstruction,
    required List<GeminiMessage> messages,
  });
}

/// يرتّب أرقام الإصدار في اسم النموذج (مثلاً 5-5 أو 6.2) ويرجع الأحدث.
String? pickNewest(Iterable<String> models, RegExp re) {
  String? pick;
  var bestV = <int>[];
  for (final m in models) {
    final match = re.firstMatch(m);
    if (match == null) continue;
    final v = match.group(1)!.split(RegExp(r'[.\-]')).map(int.parse).toList();
    if (pick == null || _cmp(v, bestV) > 0) {
      pick = m;
      bestV = v;
    }
  }
  return pick;
}

int _cmp(List<int> a, List<int> b) {
  for (var i = 0; i < a.length || i < b.length; i++) {
    final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

/// Anthropic Messages API عبر REST.
/// المفتاح في رأس `x-api-key`. ما نرسل temperature (النماذج الجديدة ترفضه).
class ClaudeClient implements PaidChatClient {
  ClaudeClient(this._http, {this.timeout = const Duration(seconds: 60)});

  final http.Client _http;
  final Duration timeout;

  static const base = 'https://api.anthropic.com/v1';

  /// أرخص نموذج حالي (Haiku 5.5، من توثيق Anthropic 2026-12). يتحدّث من /v1/models.
  static const defaultModel = 'claude-haiku-5-5';

  static final _haiku = RegExp(r'^claude-haiku-(\d+(?:-\d+)?)$');

  /// أحدث Haiku بدون تاريخ (الاسم المستعار)، أو null.
  static String? pickModel(Iterable<String> ids) => pickNewest(ids, _haiku);

  Map<String, String> _headers(String key) => {
        'x-api-key': key,
        'anthropic-version': '2023-06-01',
        'content-type': 'application/json',
      };

  Future<http.Response> _send(Future<http.Response> Function() r) =>
      GeminiClient.sendGuarded(r, timeout: timeout, classify: classify);

  @override
  Future<List<String>> listModels(String key) async {
    final res = await _send(() => _http.get(Uri.parse('$base/models?limit=100'), headers: _headers(key)));
    final json = GeminiClient.decodeJson(GeminiClient.bodyText(res));
    return [
      for (final m in (json['data'] as List? ?? const []))
        if (m is Map && m['id'] is String) m['id'] as String,
    ];
  }

  @override
  Future<String> generate({
    required String key,
    required String model,
    required String systemInstruction,
    required List<GeminiMessage> messages,
  }) async {
    final body = jsonEncode({
      'model': model,
      'max_tokens': 1024,
      'system': systemInstruction,
      // ردود قصيرة لمبتدئ: تفكير قليل يوفّر الرصيد والوقت.
      'output_config': {'effort': 'low'},
      'messages': [
        for (final m in messages) {'role': m.fromUser ? 'user' : 'assistant', 'content': m.text},
      ],
    });
    final res = await _send(() => _http.post(Uri.parse('$base/messages'), headers: _headers(key), body: body));
    final json = GeminiClient.decodeJson(GeminiClient.bodyText(res));
    if (json['stop_reason'] == 'refusal') throw const EmptyReplyFailure('refusal');
    final text = [
      for (final b in (json['content'] as List? ?? const []))
        if (b is Map && b['type'] == 'text' && b['text'] is String) b['text'] as String,
    ].join().trim();
    if (text.isEmpty) throw const EmptyReplyFailure('empty');
    return text;
  }

  static GeminiFailure classify(int status, String body) {
    final lower = body.toLowerCase();
    if (lower.contains('credit balance') || lower.contains('billing')) return NoCreditFailure(body);
    if (status == 401 || status == 403) return InvalidKeyFailure(body);
    if (status == 429) return MinuteQuotaFailure(body);
    if (status == 404) return ModelGoneFailure(body);
    return ServerFailure(body, status);
  }
}

/// OpenAI Chat Completions عبر REST. المفتاح في `Authorization: Bearer`.
class OpenAiClient implements PaidChatClient {
  OpenAiClient(this._http, {this.timeout = const Duration(seconds: 60)});

  final http.Client _http;
  final Duration timeout;

  static const base = 'https://api.openai.com/v1';

  /// أرخص نموذج نصي حالي حسب developers.openai.com/api/docs/models/gpt-6-luna
  /// (راجعناه 2026-12-07: «our most efficient model»). يتحدّث من /v1/models.
  static const defaultModel = 'gpt-6-luna';

  static final _luna = RegExp(r'^gpt-(\d+(?:\.\d+)?)-luna$');

  static String? pickModel(Iterable<String> ids) => pickNewest(ids, _luna);

  Map<String, String> _headers(String key) => {
        'authorization': 'Bearer $key',
        'content-type': 'application/json',
      };

  Future<http.Response> _send(Future<http.Response> Function() r) =>
      GeminiClient.sendGuarded(r, timeout: timeout, classify: classify);

  @override
  Future<List<String>> listModels(String key) async {
    final res = await _send(() => _http.get(Uri.parse('$base/models'), headers: _headers(key)));
    final json = GeminiClient.decodeJson(GeminiClient.bodyText(res));
    return [
      for (final m in (json['data'] as List? ?? const []))
        if (m is Map && m['id'] is String) m['id'] as String,
    ];
  }

  @override
  Future<String> generate({
    required String key,
    required String model,
    required String systemInstruction,
    required List<GeminiMessage> messages,
  }) async {
    final body = jsonEncode({
      'model': model,
      'max_completion_tokens': 1024,
      'reasoning_effort': 'low',
      'messages': [
        {'role': 'system', 'content': systemInstruction},
        for (final m in messages) {'role': m.fromUser ? 'user' : 'assistant', 'content': m.text},
      ],
    });
    final res = await _send(() => _http.post(Uri.parse('$base/chat/completions'), headers: _headers(key), body: body));
    final json = GeminiClient.decodeJson(GeminiClient.bodyText(res));
    final choices = json['choices'] as List? ?? const [];
    final msg = choices.isEmpty ? null : (choices.first as Map)['message'] as Map?;
    if (msg?['refusal'] is String) throw const EmptyReplyFailure('refusal');
    final text = (msg?['content'] as String? ?? '').trim();
    if (text.isEmpty) throw const EmptyReplyFailure('empty');
    return text;
  }

  static GeminiFailure classify(int status, String body) {
    final lower = body.toLowerCase();
    if (lower.contains('insufficient_quota') || lower.contains('billing')) return NoCreditFailure(body);
    if (status == 401 || status == 403) return InvalidKeyFailure(body);
    if (status == 429) return MinuteQuotaFailure(body);
    if (status == 404) return ModelGoneFailure(body);
    return ServerFailure(body, status);
  }
}
