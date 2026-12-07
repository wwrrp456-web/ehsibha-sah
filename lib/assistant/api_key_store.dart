import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// مكان مفتاح Gemini. المفتاح يدخله المتعلّم ويُحفظ مشفّر في الجوال بس
/// (الدستور VI). ممنوع يُكتب في الكود أو المستودع.
abstract class ApiKeyStore {
  Future<String?> read();
  Future<void> write(String key);
  Future<void> delete();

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
  static const _k = 'gemini_api_key';

  @override
  Future<String?> read() async {
    try {
      final v = await _s.read(key: _k);
      return (v == null || v.isEmpty) ? null : v;
    } catch (_) {
      // تخزين تالف (مثلاً بعد استرجاع نسخة جوال): نعتبره ما فيه مفتاح.
      return null;
    }
  }

  @override
  Future<void> write(String key) => _s.write(key: _k, value: ApiKeyStore.clean(key));

  @override
  Future<void> delete() => _s.delete(key: _k);
}

/// للاختبارات.
class InMemoryApiKeyStore implements ApiKeyStore {
  InMemoryApiKeyStore([this._key]);

  String? _key;

  @override
  Future<String?> read() async => _key;

  @override
  Future<void> write(String key) async => _key = ApiKeyStore.clean(key);

  @override
  Future<void> delete() async => _key = null;
}
