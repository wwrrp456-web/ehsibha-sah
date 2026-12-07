import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../reports/report.dart';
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
  List<Report> loadReports();
  Future<void> saveReports(List<Report> reports);
}

/// التخزين الفعلي في shared_preferences: نص JSON واحد للتقدّم وواحد للإعدادات.
class SharedPrefsProgressStore implements ProgressStore {
  SharedPrefsProgressStore(this._prefs);

  final SharedPreferences _prefs;

  static const progressKey = 'progress.v1';
  static const settingsKey = 'settings.v1';
  static const reportsKey = 'reports.v1';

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

  @override
  List<Report> loadReports() {
    final raw = _prefs.getString(reportsKey);
    if (raw == null) return const [];
    try {
      return [for (final e in jsonDecode(raw) as List) Report.fromJson(e as Map<String, dynamic>)];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> saveReports(List<Report> reports) =>
      _prefs.setString(reportsKey, jsonEncode([for (final r in reports) r.toJson()]));
}

/// تخزين في الذاكرة للاختبارات ولمعاينة الشاشات.
class InMemoryProgressStore implements ProgressStore {
  InMemoryProgressStore({Progress? progress, AppSettings? settings, List<Report>? reports})
      : progress = progress ?? Progress.empty,
        settings = settings ?? AppSettings.defaults,
        reports = reports ?? const [];

  List<Report> reports;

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

  @override
  List<Report> loadReports() => reports;

  @override
  Future<void> saveReports(List<Report> r) async => reports = r;
}

/// محتوى نسخة احتياطية بعد التحقق منه.
class BackupData {
  const BackupData(this.progress, this.settings, this.reports, {this.exportedAt});

  final Progress progress;
  final AppSettings settings;
  final List<Report> reports;
  final String? exportedAt;
}

/// ملف النسخة الاحتياطية (تصدير/استيراد JSON). يُشارك من قائمة المشاركة
/// (ومنها Google Drive) بدون سيرفر ولا حسابات.
abstract final class BackupCodec {
  static const format = 'ehsibha-sah-backup';
  static const version = 1;

  static String encode(Progress progress, AppSettings settings, {DateTime? now, List<Report> reports = const []}) =>
      const JsonEncoder.withIndent('  ').convert({
        'format': format,
        'version': version,
        'exported_at': (now ?? DateTime.now()).toIso8601String(),
        'progress': progress.toJson(),
        'settings': settings.toJson(),
        'reports': [for (final r in reports) r.toJson()],
      });

  /// يتحقق من البنية كاملة ويرمي FormatException برسالة واضحة لو الملف غلط.
  /// ما يغيّر شي: التطبيق يستبدل البيانات بعد تأكيد المستخدم.
  static BackupData decodeFull(String text) {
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
    if (j['progress'] is! Map<String, dynamic>) {
      throw const FormatException('النسخة الاحتياطية ما فيها بيانات تقدّم');
    }
    final progress = Progress.fromJson(j['progress'] as Map<String, dynamic>);
    final settings = j['settings'] is Map<String, dynamic>
        ? AppSettings.fromJson(j['settings'] as Map<String, dynamic>)
        : AppSettings.defaults;
    final rawReports = j['reports'];
    if (rawReports != null && rawReports is! List) {
      throw const FormatException('قائمة البلاغات في الملف تالفة');
    }
    final reports = [
      for (final e in (rawReports as List? ?? const []))
        Report.fromJson(e is Map<String, dynamic> ? e : throw const FormatException('بلاغ تالف في الملف')),
    ];
    return BackupData(progress, settings, reports, exportedAt: j['exported_at'] as String?);
  }

  /// للتوافق مع الاستدعاءات القديمة.
  static (Progress, AppSettings) decode(String text) {
    final d = decodeFull(text);
    return (d.progress, d.settings);
  }
}
