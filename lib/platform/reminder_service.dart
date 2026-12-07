import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// نص التذكير من صفّور.
abstract final class ReminderTexts {
  static const title = 'صفّور يذكّرك';
  static const body = 'وقت مراجعتك ودرسك! خمس دقايق تثبّت اللي تعلّمته وتحافظ على سلسلتك.';
}

/// التذكير اليومي. يُستبدل في الاختبارات بنسخة وهمية.
abstract class ReminderService {
  /// يطلب إذن الإشعارات (أندرويد 13+). يرجّع true لو ممنوح.
  Future<bool> requestPermission();

  /// يجدول تذكيراً يومياً غير دقيق (بدون منبّهات دقيقة) الساعة [minutes] من منتصف الليل.
  Future<void> schedule(int minutes);

  Future<void> cancel();
}

class LocalNotificationsReminderService implements ReminderService {
  LocalNotificationsReminderService([FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const _id = 1;
  static const _channel = AndroidNotificationDetails(
    'daily_reminder',
    'التذكير اليومي',
    channelDescription: 'تذكير يومي من صفّور بالمراجعة والدرس',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );

  Future<void> _init() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      debugPrint('تعذّر تحديد المنطقة الزمنية، نستخدم UTC: $e');
    }
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
  }

  /// أول موعد قادم للساعة [minutes] (اليوم لو ما فات، وإلا بكرة).
  @visibleForTesting
  static tz.TZDateTime nextInstance(tz.TZDateTime now, int minutes) {
    var t = tz.TZDateTime(now.location, now.year, now.month, now.day, minutes ~/ 60, minutes % 60);
    if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
    return t;
  }

  @override
  Future<void> schedule(int minutes) async {
    await _init();
    await _plugin.zonedSchedule(
      id: _id,
      title: ReminderTexts.title,
      body: ReminderTexts.body,
      scheduledDate: nextInstance(tz.TZDateTime.now(tz.local), minutes),
      notificationDetails: const NotificationDetails(android: _channel),
      // غير دقيق عمداً: ما نحتاج إذن المنبّهات الدقيقة، ويوفّر البطارية.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> cancel() async {
    await _init();
    await _plugin.cancel(id: _id);
  }
}

class NoopReminderService implements ReminderService {
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> schedule(int minutes) async {}
  @override
  Future<void> cancel() async {}
}

final reminderServiceProvider = Provider<ReminderService>((ref) => NoopReminderService());
