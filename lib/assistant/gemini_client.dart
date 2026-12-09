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

/// النت موجود بس ضعيف: الطلب طوّل (timeout) أو انقطع الرد في النص.
/// فرع من [OfflineFailure] عشان أي مكان يتعامل مع «بدون نت» يشمله.
class WeakNetworkFailure extends OfflineFailure {
  const WeakNetworkFailure([super.detail]);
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
  GeminiClient(
    this._http, {
    this.timeout = const Duration(seconds: 40),
    this.firstByteTimeout = const Duration(seconds: 45),
    this.idleTimeout = const Duration(seconds: 30),
  });

  final http.Client _http;

  /// مهلة الطلبات العادية (قائمة النماذج).
  final Duration timeout;

  /// كم نستنى لين يبدأ الرد يوصل (يشمل وقت تفكير النموذج).
  final Duration firstByteTimeout;

  /// أقصى سكوت بين قطعة وقطعة من الرد. النت الضعيف يوصّل ببطء بس يوصّل،
  /// فما نقطع إلا لو وقف الوصول تماماً هالمدة (بدل مهلة واحدة على الرد كله).
  final Duration idleTimeout;

  /// نماذج رفضت `thinkingLevel` (400)، فنرسل لها بدونه.
  static final _noThinkingLevel = <String>{};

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
    final res = await _sendWithFallbackRes(
        (h) => _http.get(_uri('models', k, inHeader: h, query: const {'pageSize': '1000'}), headers: _headers(k, inHeader: h)));
    final json = _decode(_text(res));
    final models = (json['models'] as List?) ?? const [];
    return [
      for (final m in models.whereType<Map<String, dynamic>>())
        if (((m['supportedGenerationMethods'] as List?) ?? const []).contains('generateContent'))
          (m['name'] as String).replaceFirst('models/', ''),
    ];
  }

  /// يولّد رد بالبث (streaming): الكلام يوصل قطعة قطعة و[onPartial] ينادى بالنص
  /// المتجمّع لين الحين. [messages] المحادثة بالترتيب (لازم تبدأ برسالة من المتعلّم).
  ///
  /// ليش البث؟ على النت الضعيف الرد الكامل ممكن ياخذ وقت طويل ويقطع قبل ما يوصل
  /// شي. بالبث المتعلّم يشوف الرد يتكتب، والمهلة تحسب السكوت بين القطع، مو الرد كله.
  Future<String> generate({
    required String key,
    required String model,
    required String systemInstruction,
    required List<GeminiMessage> messages,
    void Function(String text)? onPartial,
  }) async {
    String body({required bool thinking}) => jsonEncode({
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
          'generationConfig': {
            'temperature': 0.7,
            // تفكير قليل = أول كلمة توصل أسرع، والاتصال يظل مفتوح وقت أقل.
            if (thinking) 'thinkingConfig': {'thinkingLevel': 'low'},
          },
        });
    final k = key.trim();
    final thinking = !_noThinkingLevel.contains(model);
    Future<String> run(String b) => _sendWithFallback((h) => _stream(
          _uri('models/$model:streamGenerateContent', k, inHeader: h, query: const {'alt': 'sse'}),
          _headers(k, inHeader: h),
          b,
          onPartial,
        ));
    try {
      return await run(body(thinking: thinking));
    } on ServerFailure catch (f) {
      // نموذج ما يدعم thinkingLevel: نعيد مرة بدونه ونتذكّر.
      if (thinking && f.status == 400 && f.detail.toLowerCase().contains('think')) {
        _noThinkingLevel.add(model);
        return run(body(thinking: false));
      }
      rethrow;
    }
  }

  /// يرسل طلب البث ويجمع النص. أخطاء الشبكة قبل الاتصال ← [OfflineFailure]،
  /// وبعد ما بدأ الرد يوصل (أو لو طوّل) ← [WeakNetworkFailure].
  Future<String> _stream(Uri uri, Map<String, String> headers, String body, void Function(String)? onPartial) async {
    final abort = Completer<void>();
    void cancel() {
      if (!abort.isCompleted) abort.complete();
    }

    final req = http.AbortableRequest('POST', uri, abortTrigger: abort.future)
      ..headers.addAll(headers)
      ..body = body;
    var connected = false;
    try {
      final res = await _http.send(req).timeout(firstByteTimeout);
      connected = true;
      if (res.statusCode != 200) {
        final err = await utf8.decodeStream(res.stream).timeout(idleTimeout);
        throw classify(res.statusCode, err);
      }
      final text = StringBuffer();
      final raw = StringBuffer();
      var sawData = false;
      String? blockReason;
      final lines = res.stream.timeout(idleTimeout).transform(utf8.decoder).transform(const LineSplitter());
      await for (final line in lines) {
        if (!line.startsWith('data:')) {
          if (!sawData) raw.writeln(line);
          continue;
        }
        sawData = true;
        final payload = line.substring(5).trim();
        if (payload.isEmpty) continue;
        final Map<String, dynamic> json;
        try {
          json = jsonDecode(payload) as Map<String, dynamic>;
        } catch (_) {
          continue;
        }
        blockReason ??= (json['promptFeedback'] as Map?)?['blockReason'] as String?;
        final piece = _textOf(json);
        if (piece.isNotEmpty) {
          text.write(piece);
          onPartial?.call(text.toString());
        }
      }
      var out = text.toString().trim();
      if (!sawData && raw.isNotEmpty) {
        // رد كامل بدون SSE (بعض الوسطاء يجمعونه): نقرأه كـ JSON عادي أو قائمة.
        final decoded = _decodeAny(raw.toString());
        final chunks = decoded is List ? decoded.whereType<Map<String, dynamic>>() : [decoded as Map<String, dynamic>];
        for (final c in chunks) {
          blockReason ??= (c['promptFeedback'] as Map?)?['blockReason'] as String?;
        }
        out = chunks.map(_textOf).join().trim();
      }
      if (out.isEmpty) throw EmptyReplyFailure(blockReason ?? 'empty');
      return out;
    } on TimeoutException catch (e) {
      cancel();
      throw WeakNetworkFailure('$e');
    } on SocketException catch (e) {
      cancel();
      throw connected ? WeakNetworkFailure('$e') : OfflineFailure('$e');
    } on HandshakeException catch (e) {
      cancel();
      throw WeakNetworkFailure('$e');
    } on http.ClientException catch (e) {
      cancel();
      throw connected ? WeakNetworkFailure('$e') : OfflineFailure('$e');
    } on HttpException catch (e) {
      cancel();
      throw WeakNetworkFailure('$e');
    }
  }

  /// نص قطعة واحدة من الرد (بدون أجزاء التفكير).
  static String _textOf(Map<String, dynamic> json) {
    final candidates = (json['candidates'] as List?) ?? const [];
    if (candidates.isEmpty) return '';
    final parts = (((candidates.first as Map)['content'] as Map?)?['parts'] as List?) ?? const <dynamic>[];
    return parts
        .whereType<Map<String, dynamic>>()
        .where((p) => p['thought'] != true)
        .map((p) => p['text'])
        .whereType<String>()
        .join();
  }

  static Object _decodeAny(String body) {
    try {
      final v = jsonDecode(body);
      if (v is Map<String, dynamic> || v is List) return v as Object;
    } catch (_) {}
    throw const ServerFailure('رد مو مفهوم');
  }

  Future<http.Response> _sendWithFallbackRes(Future<http.Response> Function(bool inHeader) request) =>
      _sendWithFallback((h) => _send(() => request(h)));

  Future<T> _sendWithFallback<T>(Future<T> Function(bool inHeader) request) async {
    try {
      return await request(true);
    } on KeyTypeFailure {
      return request(false);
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
      throw WeakNetworkFailure('$e');
    } on http.ClientException catch (e) {
      throw OfflineFailure('$e');
    } on HandshakeException catch (e) {
      throw WeakNetworkFailure('$e');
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
