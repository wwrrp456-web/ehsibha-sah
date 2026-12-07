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

  /// فحص شكلي سريع قبل ما نتصل (مفاتيح Google حروف وأرقام و - و _).
  static bool looksLikeKey(String key) => RegExp(r'^[A-Za-z0-9_\-]{30,60}$').hasMatch(key.trim());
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
  Future<void> write(String key) => _s.write(key: _k, value: key.trim());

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
  Future<void> write(String key) async => _key = key.trim();

  @override
  Future<void> delete() async => _key = null;
}
