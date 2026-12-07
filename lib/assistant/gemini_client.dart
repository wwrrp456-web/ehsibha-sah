import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// أسباب فشل طلب المساعد (Gemini أو Claude أو ChatGPT)، كل واحد له رسالة واضحة في الواجهة.
sealed class GeminiFailure implements Exception {
  const GeminiFailure([this.detail = '']);
  final String detail;

  @override
  String toString() => '$runtimeType($detail)';
}

/// المفتاح غلط أو انحذف أو ما له صلاحية.
class InvalidKeyFailure extends GeminiFailure {
  const InvalidKeyFailure([super.detail]);
}

/// خلصت الحصة اليومية لهذا النموذج (429 PerDay، أو 429 بدون تفصيل).
class DailyQuotaFailure extends GeminiFailure {
  const DailyQuotaFailure([super.detail]);
}

/// طلبات كثير في دقيقة (429 PerMinute): يستنى شوي.
class MinuteQuotaFailure extends GeminiFailure {
  const MinuteQuotaFailure([super.detail]);
}

/// ما فيه إنترنت أو انقطع الاتصال.
class OfflineFailure extends GeminiFailure {
  const OfflineFailure([super.detail]);
}

/// النموذج انشال أو تغيّر اسمه (404).
class ModelGoneFailure extends GeminiFailure {
  const ModelGoneFailure([super.detail]);
}

/// مفتاح auth جديد (AQ.) Google رفضت نوعه (401 ACCESS_TOKEN_TYPE_UNSUPPORTED).
class KeyTypeFailure extends GeminiFailure {
  const KeyTypeFailure([super.detail]);
}

/// Gemini مو متاح في منطقة المستخدم.
class RegionFailure extends GeminiFailure {
  const RegionFailure([super.detail]);
}

/// الرد انحجب أو جا فاضي.
class EmptyReplyFailure extends GeminiFailure {
  const EmptyReplyFailure([super.detail]);
}

/// الحساب ما فيه رصيد (Claude وChatGPT مدفوعين).
class NoCreditFailure extends GeminiFailure {
  const NoCreditFailure([super.detail]);
}

/// خطأ من السيرفر (5xx) أو شي غير متوقع.
class ServerFailure extends GeminiFailure {
  const ServerFailure([super.detail, this.status = 0]);
  final int status;
}

@immutable
class GeminiMessage {
  const GeminiMessage({required this.fromUser, required this.text});
  final bool fromUser;
  final String text;
}

/// اتصال REST مباشر بـ Gemini API (حزمة google_generative_ai متوقفة).
/// المفتاح يروح في الرأس `x-goog-api-key`، مو في الرابط.
class GeminiClient {
  GeminiClient(this._http, {this.timeout = const Duration(seconds: 40)});

  final http.Client _http;
  final Duration timeout;

  static const base = 'https://generativelanguage.googleapis.com/v1beta';

  /// المفتاح (القديم AIza أو الجديد AQ.) يروح في الرأس `x-goog-api-key`، وهذا
  /// اللي يقبله Google للنوعين. لو رفض نوع المفتاح نجرّب مرة وحدة بـ `?key=`.
  Map<String, String> _headers(String key, {bool inHeader = true}) => {
        if (inHeader) 'x-goog-api-key': key,
        'Content-Type': 'application/json',
      };

  Uri _uri(String path, String key, {bool inHeader = true, Map<String, String> query = const {}}) =>
      Uri.parse('$base/$path').replace(queryParameters: {...query, if (!inHeader) 'key': key});

  /// النماذج اللي تدعم generateContent (بدون "models/"). يُستخدم أيضاً لاختبار المفتاح
  /// لأنه ما يستهلك من حصة التوليد.
  Future<List<String>> listModels(String key) async {
    final k = key.trim();
    final res = await _sendWithFallback(
        (h) => _http.get(_uri('models', k, inHeader: h, query: const {'pageSize': '1000'}), headers: _headers(k, inHeader: h)));
    final json = _decode(_text(res));
    final models = (json['models'] as List?) ?? const [];
    return [
      for (final m in models.whereType<Map<String, dynamic>>())
        if (((m['supportedGenerationMethods'] as List?) ?? const []).contains('generateContent'))
          (m['name'] as String).replaceFirst('models/', ''),
    ];
  }

  /// يولّد رد. [messages] المحادثة بالترتيب (لازم تبدأ برسالة من المتعلّم).
  Future<String> generate({
    required String key,
    required String model,
    required String systemInstruction,
    required List<GeminiMessage> messages,
  }) async {
    final body = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': systemInstruction},
        ],
      },
      'contents': [
        for (final m in messages)
          {
            'role': m.fromUser ? 'user' : 'model',
            'parts': [
              {'text': m.text},
            ],
          },
      ],
      'generationConfig': {'temperature': 0.7},
    });
    final k = key.trim();
    final res = await _sendWithFallback((h) => _http.post(
          _uri('models/$model:generateContent', k, inHeader: h),
          headers: _headers(k, inHeader: h),
          body: body,
        ));
    final json = _decode(_text(res));
    final candidates = (json['candidates'] as List?) ?? const [];
    final parts = candidates.isEmpty
        ? const <dynamic>[]
        : (((candidates.first as Map)['content'] as Map?)?['parts'] as List?) ?? const <dynamic>[];
    final text = parts
        .whereType<Map<String, dynamic>>()
        .where((p) => p['thought'] != true)
        .map((p) => p['text'])
        .whereType<String>()
        .join()
        .trim();
    if (text.isEmpty) {
      throw EmptyReplyFailure('${(json['promptFeedback'] as Map?)?['blockReason'] ?? 'empty'}');
    }
    return text;
  }

  Future<http.Response> _sendWithFallback(Future<http.Response> Function(bool inHeader) request) async {
    try {
      return await _send(() => request(true));
    } on KeyTypeFailure {
      return _send(() => request(false));
    }
  }

  Future<http.Response> _send(Future<http.Response> Function() request) =>
      sendGuarded(request, timeout: timeout, classify: classify);

  /// يرسل الطلب ويحوّل أخطاء الشبكة لـ [OfflineFailure] وأي رد غير 200 عبر [classify].
  /// مشترك بين كل الجهات.
  static Future<http.Response> sendGuarded(
    Future<http.Response> Function() request, {
    required Duration timeout,
    required GeminiFailure Function(int status, String body) classify,
  }) async {
    final http.Response res;
    try {
      res = await request().timeout(timeout);
    } on SocketException catch (e) {
      throw OfflineFailure('$e');
    } on TimeoutException catch (e) {
      throw OfflineFailure('$e');
    } on http.ClientException catch (e) {
      throw OfflineFailure('$e');
    } on HandshakeException catch (e) {
      throw OfflineFailure('$e');
    }
    if (res.statusCode == 200) return res;
    throw classify(res.statusCode, _text(res));
  }

  /// الرد دايم UTF-8 (فيه عربي) حتى لو الرأس ما ذكر الترميز.
  static String bodyText(http.Response r) => _text(r);

  static Map<String, dynamic> decodeJson(String body) => _decode(body);

  static String _text(http.Response r) => utf8.decode(r.bodyBytes, allowMalformed: true);

  static Map<String, dynamic> _decode(String body) {
    try {
      return jsonDecode(body) as Map<String, dynamic>;
    } catch (_) {
      throw const ServerFailure('رد مو مفهوم');
    }
  }

  /// يحوّل رد الخطأ لسبب واضح. عام عشان نختبره.
  static GeminiFailure classify(int status, String body) {
    final lower = body.toLowerCase();
    if (status == 429) {
      if (lower.contains('perminute') || lower.contains('per_minute') || lower.contains('per minute')) {
        return MinuteQuotaFailure(body);
      }
      return DailyQuotaFailure(body);
    }
    if (lower.contains('api_key_invalid') ||
        lower.contains('api key not valid') ||
        lower.contains('api_key_service_blocked')) {
      return InvalidKeyFailure(body);
    }
    if (lower.contains('location is not supported')) return RegionFailure(body);
    if (lower.contains('access_token_type_unsupported')) return KeyTypeFailure(body);
    if (status == 401 || status == 403) return InvalidKeyFailure(body);
    if (status == 404) return ModelGoneFailure(body);
    return ServerFailure(body, status);
  }
}
