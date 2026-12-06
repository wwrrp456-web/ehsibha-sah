import 'package:flutter/foundation.dart';

import '../../core/theme/app_tokens.dart';

/// وضع الألوان: يتبع الجوال أو يختاره المتعلّم.
enum AppThemeMode { system, light, dark }

/// إعدادات المتعلّم (تُحفظ محلياً مع التقدّم). الواجهة في شاشة الإعدادات لاحقاً.
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.system,
    this.lessonTextScale = LessonTextScale.normal,
    this.soundEnabled = true,
    this.reminderMinutes,
  });

  static const defaults = AppSettings();

  final AppThemeMode themeMode;
  final LessonTextScale lessonTextScale;
  final bool soundEnabled;

  /// وقت التذكير اليومي بالدقائق من منتصف الليل (مثلاً 20:30 = 1230)، أو null لو مطفي.
  final int? reminderMinutes;

  AppSettings copyWith({
    AppThemeMode? themeMode,
    LessonTextScale? lessonTextScale,
    bool? soundEnabled,
    int? Function()? reminderMinutes,
  }) =>
      AppSettings(
        themeMode: themeMode ?? this.themeMode,
        lessonTextScale: lessonTextScale ?? this.lessonTextScale,
        soundEnabled: soundEnabled ?? this.soundEnabled,
        reminderMinutes: reminderMinutes != null ? reminderMinutes() : this.reminderMinutes,
      );

  Map<String, dynamic> toJson() => {
        'theme_mode': themeMode.name,
        'lesson_text_scale': lessonTextScale.name,
        'sound': soundEnabled,
        'reminder_minutes': reminderMinutes,
      };

  /// متسامح: أي قيمة ناقصة أو غريبة ترجع للافتراضي.
  factory AppSettings.fromJson(Map<String, dynamic> j) {
    T pick<T extends Enum>(List<T> values, Object? name, T fallback) =>
        values.where((v) => v.name == name).firstOrNull ?? fallback;
    final reminder = j['reminder_minutes'];
    return AppSettings(
      themeMode: pick(AppThemeMode.values, j['theme_mode'], AppThemeMode.system),
      lessonTextScale: pick(LessonTextScale.values, j['lesson_text_scale'], LessonTextScale.normal),
      soundEnabled: j['sound'] is bool ? j['sound'] as bool : true,
      reminderMinutes: reminder is int && reminder >= 0 && reminder < 24 * 60 ? reminder : null,
    );
  }
}
