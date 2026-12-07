import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../progress/models/progress.dart' show dayKey;

/// الطبقتين: Flash أساسي، وFlash-Lite احتياط لما تخلص حصة Flash اليومية.
enum ModelTier { flash, lite }

/// حالة اختيار النموذج المحفوظة (أسماء النماذج + أي طبقة خلصت حصتها اليوم).
@immutable
class ModelRouterState {
  const ModelRouterState({
    this.flashModel = defaultFlash,
    this.liteModel = defaultLite,
    this.flashExhaustedDay,
    this.liteExhaustedDay,
    this.claudeModel = defaultClaude,
    this.openaiModel = defaultOpenai,
  });

  /// الجهات المدفوعة الاختيارية: أرخص نموذج، ويتحدّث عند اختبار المفتاح.
  static const defaultClaude = 'claude-haiku-5-5';
  static const defaultOpenai = 'gpt-6-luna';

  final String claudeModel;
  final String openaiModel;

  /// راجعناها في توثيق Google (ai.google.dev/gemini-api/docs/models) يوم 2026-12-06:
  /// «For any new projects, use our latest models: 3.5 Flash-Lite or 3.8 Flash».
  /// ولأن الأسماء تتغيّر، التطبيق يحدّثها من models.list عند اختبار المفتاح.
  static const defaultFlash = 'gemini-3.8-flash';
  static const defaultLite = 'gemini-3.5-flash-lite';

  final String flashModel;
  final String liteModel;
  final String? flashExhaustedDay;
  final String? liteExhaustedDay;

  String modelOf(ModelTier t) => t == ModelTier.flash ? flashModel : liteModel;

  bool isExhausted(ModelTier t, String today) =>
      (t == ModelTier.flash ? flashExhaustedDay : liteExhaustedDay) == today;

  /// الطبقات المتاحة اليوم بالترتيب (Flash أول). يوم جديد ← Flash يرجع تلقائياً.
  List<ModelTier> available(String today) => [
        for (final t in ModelTier.values)
          if (!isExhausted(t, today)) t,
      ];

  ModelRouterState markExhausted(ModelTier t, String today) => ModelRouterState(
        flashModel: flashModel,
        liteModel: liteModel,
        flashExhaustedDay: t == ModelTier.flash ? today : flashExhaustedDay,
        liteExhaustedDay: t == ModelTier.lite ? today : liteExhaustedDay,
        claudeModel: claudeModel,
        openaiModel: openaiModel,
      );

  /// خلصت حصة Gemini المجانية اليوم (الطبقتين)؟
  bool geminiExhausted(String today) => available(today).isEmpty;

  ModelRouterState withModels({String? flash, String? lite, String? claude, String? openai}) => ModelRouterState(
        flashModel: flash ?? flashModel,
        liteModel: lite ?? liteModel,
        flashExhaustedDay: flashExhaustedDay,
        liteExhaustedDay: liteExhaustedDay,
        claudeModel: claude ?? claudeModel,
        openaiModel: openai ?? openaiModel,
      );

  Map<String, dynamic> toJson() => {
        'flash': flashModel,
        'lite': liteModel,
        'flash_exhausted': flashExhaustedDay,
        'lite_exhausted': liteExhaustedDay,
        'claude': claudeModel,
        'openai': openaiModel,
      };

  factory ModelRouterState.fromJson(Map<String, dynamic> j) => ModelRouterState(
        flashModel: (j['flash'] as String?) ?? defaultFlash,
        liteModel: (j['lite'] as String?) ?? defaultLite,
        flashExhaustedDay: j['flash_exhausted'] as String?,
        liteExhaustedDay: j['lite_exhausted'] as String?,
        claudeModel: (j['claude'] as String?) ?? defaultClaude,
        openaiModel: (j['openai'] as String?) ?? defaultOpenai,
      );

  /// يوم حصة Google: تتجدد منتصف الليل بتوقيت المحيط الهادي (نستخدم UTC-8 ثابت).
  static String quotaDay(DateTime now) => dayKey(now.toUtc().subtract(const Duration(hours: 8)));

  /// يختار أحدث Flash وأحدث Flash-Lite ثابتين (بدون preview/exp) من قائمة النماذج.
  static ({String? flash, String? lite}) pickLatest(Iterable<String> models) {
    String? best(RegExp re) {
      String? pick;
      var bestV = <int>[];
      for (final m in models) {
        final match = re.firstMatch(m);
        if (match == null) continue;
        final v = match.group(1)!.split('.').map(int.parse).toList();
        if (pick == null || _cmp(v, bestV) > 0) {
          pick = m;
          bestV = v;
        }
      }
      return pick;
    }

    return (
      flash: best(RegExp(r'^gemini-(\d+(?:\.\d+)*)-flash$')),
      lite: best(RegExp(r'^gemini-(\d+(?:\.\d+)*)-flash-lite$')),
    );
  }

  static int _cmp(List<int> a, List<int> b) {
    for (var i = 0; i < a.length || i < b.length; i++) {
      final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
      if (x != y) return x.compareTo(y);
    }
    return 0;
  }
}

/// حفظ حالة النماذج (بدون أي بيانات شخصية ولا المفتاح).
abstract class ModelRouterStore {
  ModelRouterState load();
  Future<void> save(ModelRouterState s);
}

class SharedPrefsModelRouterStore implements ModelRouterStore {
  SharedPrefsModelRouterStore(this._prefs);
  final SharedPreferences _prefs;
  static const key = 'assistant.models.v1';

  static Future<SharedPrefsModelRouterStore> open() async =>
      SharedPrefsModelRouterStore(await SharedPreferences.getInstance());

  @override
  ModelRouterState load() {
    final raw = _prefs.getString(key);
    if (raw == null) return const ModelRouterState();
    try {
      return ModelRouterState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const ModelRouterState();
    }
  }

  @override
  Future<void> save(ModelRouterState s) => _prefs.setString(key, jsonEncode(s.toJson()));
}

class InMemoryModelRouterStore implements ModelRouterStore {
  InMemoryModelRouterStore([this.state = const ModelRouterState()]);
  ModelRouterState state;

  @override
  ModelRouterState load() => state;

  @override
  Future<void> save(ModelRouterState s) async => state = s;
}
