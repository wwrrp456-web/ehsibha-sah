import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/app_settings.dart';
import 'models/progress.dart';

/// مكان حفظ التقدّم والإعدادات على الجهاز. بدون سيرفر وبدون حسابات (الدستور IV).
///
/// القراءة متزامنة (البيانات صغيرة وتتحمّل مرة وحدة عند التشغيل)،
/// والكتابة async.
abstract class ProgressStore {
  Progress loadProgress();
  Future<void> saveProgress(Progress progress);
  AppSettings loadSettings();
  Future<void> saveSettings(AppSettings settings);
}

/// التخزين الفعلي في shared_preferences: نص JSON واحد للتقدّم وواحد للإعدادات.
class SharedPrefsProgressStore implements ProgressStore {
  SharedPrefsProgressStore(this._prefs);

  final SharedPreferences _prefs;

  static const progressKey = 'progress.v1';
  static const settingsKey = 'settings.v1';

  /// لو لقينا تقدّم تالف ما نمسحه: ننسخه هنا عشان ما يضيع، ونبدأ من جديد.
  static const corruptBackupKey = 'progress.corrupt';

  static Future<SharedPrefsProgressStore> open() async =>
      SharedPrefsProgressStore(await SharedPreferences.getInstance());

  @override
  Progress loadProgress() {
    final raw = _prefs.getString(progressKey);
    if (raw == null) return Progress.empty;
    try {
      return Progress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('تقدّم تالف، نبدأ من جديد ونحتفظ بنسخة: $e');
      _prefs.setString(corruptBackupKey, raw);
      return Progress.empty;
    }
  }

  @override
  Future<void> saveProgress(Progress progress) => _prefs.setString(progressKey, jsonEncode(progress.toJson()));

  @override
  AppSettings loadSettings() {
    final raw = _prefs.getString(settingsKey);
    if (raw == null) return AppSettings.defaults;
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return AppSettings.defaults;
    }
  }

  @override
  Future<void> saveSettings(AppSettings settings) => _prefs.setString(settingsKey, jsonEncode(settings.toJson()));
}

/// تخزين في الذاكرة للاختبارات ولمعاينة الشاشات.
class InMemoryProgressStore implements ProgressStore {
  InMemoryProgressStore({Progress? progress, AppSettings? settings})
      : progress = progress ?? Progress.empty,
        settings = settings ?? AppSettings.defaults;

  Progress progress;
  AppSettings settings;
  int saveCount = 0;

  @override
  Progress loadProgress() => progress;

  @override
  Future<void> saveProgress(Progress p) async {
    progress = p;
    saveCount++;
  }

  @override
  AppSettings loadSettings() => settings;

  @override
  Future<void> saveSettings(AppSettings s) async => settings = s;
}

/// ملف النسخة الاحتياطية (تصدير/استيراد JSON). واجهته في الإعدادات لاحقاً،
/// وGoogle Drive يحفظ نفس الملف.
abstract final class BackupCodec {
  static const format = 'ehsibha-sah-backup';
  static const version = 1;

  static String encode(Progress progress, AppSettings settings, {DateTime? now}) =>
      const JsonEncoder.withIndent('  ').convert({
        'format': format,
        'version': version,
        'exported_at': (now ?? DateTime.now()).toIso8601String(),
        'progress': progress.toJson(),
        'settings': settings.toJson(),
      });

  /// يرمي FormatException برسالة واضحة لو الملف مو نسخة احتياطية من التطبيق.
  static (Progress, AppSettings) decode(String text) {
    final Object? j;
    try {
      j = jsonDecode(text);
    } on FormatException {
      throw const FormatException('الملف مو JSON صالح');
    }
    if (j is! Map<String, dynamic> || j['format'] != format) {
      throw const FormatException('هذا الملف مو نسخة احتياطية من «احسبها صح»');
    }
    if (j['version'] is! int || (j['version'] as int) > version) {
      throw const FormatException('النسخة الاحتياطية من إصدار أحدث للتطبيق');
    }
    final progress = Progress.fromJson(j['progress'] as Map<String, dynamic>);
    final settings = j['settings'] is Map<String, dynamic>
        ? AppSettings.fromJson(j['settings'] as Map<String, dynamic>)
        : AppSettings.defaults;
    return (progress, settings);
  }
}
