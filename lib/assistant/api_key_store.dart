import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'ai_provider.dart';

/// مكان مفاتيح المساعد (مفتاح لكل جهة). المفتاح يدخله المتعلّم ويُحفظ مشفّر
/// في الجوال بس (الدستور VI). ممنوع يُكتب في الكود أو المستودع.
abstract class ApiKeyStore {
  Future<String?> read([AiProvider provider = AiProvider.gemini]);
  Future<void> write(String key, [AiProvider provider = AiProvider.gemini]);
  Future<void> delete([AiProvider provider = AiProvider.gemini]);

  /// كل المفاتيح المحفوظة.
  Future<Map<AiProvider, String>> readAll() async {
    final out = <AiProvider, String>{};
    for (final p in AiProvider.values) {
      final k = await read(p);
      if (k != null) out[p] = k;
    }
    return out;
  }

  /// عرض آمن: `AIza••••1234` (المفتاح ما يظهر كامل أبداً).
  static String mask(String key) {
    final k = key.trim();
    if (k.length < 10) return '••••';
    return '${k.substring(0, 4)}••••${k.substring(k.length - 4)}';
  }

  /// ينظّف المفتاح الملصوق: يشيل المسافات والأسطر وعلامات التنصيص.
  static String clean(String key) => key.replaceAll(RegExp(r'''[\s"'`]'''), '');

  /// شكل معروف؟ القديم `AIza...` (39 حرف) والجديد `AQ.` (مفاتيح auth من 2026).
  /// هذا للتنبيه بس، والحكم النهائي لاختبار المفتاح الحقيقي مع Google.
  static bool looksLikeKey(String key) {
    final k = clean(key);
    return RegExp(r'^AIza[A-Za-z0-9_\-]{30,}$').hasMatch(k) || RegExp(r'^AQ\.[A-Za-z0-9_.\-]{20,}$').hasMatch(k);
  }
}

/// التخزين الفعلي: Android Keystore عبر flutter_secure_storage.
class SecureApiKeyStore implements ApiKeyStore {
  SecureApiKeyStore([FlutterSecureStorage? storage]) : _s = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _s;

  @override
  Future<String?> read([AiProvider provider = AiProvider.gemini]) async {
    try {
      final v = await _s.read(key: provider.storageKey);
      return (v == null || v.isEmpty) ? null : v;
    } catch (_) {
      // تخزين تالف (مثلاً بعد استرجاع نسخة جوال): نعتبره ما فيه مفتاح.
      return null;
    }
  }

  @override
  Future<void> write(String key, [AiProvider provider = AiProvider.gemini]) =>
      _s.write(key: provider.storageKey, value: ApiKeyStore.clean(key));

  @override
  Future<void> delete([AiProvider provider = AiProvider.gemini]) => _s.delete(key: provider.storageKey);

  @override
  Future<Map<AiProvider, String>> readAll() async {
    final out = <AiProvider, String>{};
    for (final p in AiProvider.values) {
      final k = await read(p);
      if (k != null) out[p] = k;
    }
    return out;
  }
}

/// للاختبارات.
class InMemoryApiKeyStore implements ApiKeyStore {
  InMemoryApiKeyStore([String? geminiKey, Map<AiProvider, String> others = const {}])
      : _keys = {AiProvider.gemini: ?geminiKey, ...others};

  final Map<AiProvider, String> _keys;

  @override
  Future<String?> read([AiProvider provider = AiProvider.gemini]) async => _keys[provider];

  @override
  Future<void> write(String key, [AiProvider provider = AiProvider.gemini]) async =>
      _keys[provider] = ApiKeyStore.clean(key);

  @override
  Future<void> delete([AiProvider provider = AiProvider.gemini]) async => _keys.remove(provider);

  @override
  Future<Map<AiProvider, String>> readAll() async => Map.of(_keys);
}
