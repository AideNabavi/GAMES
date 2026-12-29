import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'store.dart';

/// Reliable reminders: exact alarms, Android 13 notification permission,
/// re-scheduling after reboot (plugin's boot receiver + rescheduleAll on launch),
/// and battery-optimization whitelist.
class Notif {
  static final _p = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation(await FlutterTimezone.getLocalTimezone()));
    } catch (_) {}
    await _p.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    ));
  }

  /// Call from onboarding / settings button.
  static Future<void> askPermissions() async {
    final a = _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await a?.requestNotificationsPermission();      // Android 13+
    await a?.requestExactAlarmsPermission();        // Android 12+ (SCHEDULE_EXACT_ALARM)
  }

  /// Xiaomi / Samsung / Oppo kill background work: ask to ignore battery optimisation.
  static Future<void> askBackgroundPermission() async {
    await Permission.ignoreBatteryOptimizations.request();
  }

  static NotificationDetails _d(String? sound) {
    final custom = store.sound && sound != null && sound.isNotEmpty;
    // built-in = file in res/raw ; anything with a slash = file imported from the phone
    final isFile = custom && sound!.contains('/');
    return NotificationDetails(
      android: AndroidNotificationDetails(
        // channel settings are immutable after creation -> one channel per combination
        'ch_${store.sound ? (custom ? (isFile ? 'f${sound.hashCode}' : sound) : 'default') : 'mute'}_${store.vibrate}',
        'Reminders',
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.alarm,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        fullScreenIntent: true,
        playSound: store.sound,
        enableVibration: store.vibrate,
        sound: !custom ? null : isFile ? UriAndroidNotificationSound(Uri.file(sound!).toString()) : RawResourceAndroidNotificationSound(sound),
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }

  static Future<void> _zoned(int id, String title, String body, tz.TZDateTime when,
      String? sound, DateTimeComponents? match) async {
    Future<void> go(AndroidScheduleMode m) => _p.zonedSchedule(id, title, body, when, _d(sound),
        androidScheduleMode: m,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: match);
    try {
      await go(AndroidScheduleMode.exactAllowWhileIdle);
    } catch (e) {
      debugPrint('exact alarm denied, falling back: $e');
      try { await go(AndroidScheduleMode.inexactAllowWhileIdle); } catch (_) {}
    }
  }

  static Future<void> scheduleAt(int id, String title, String body, DateTime when, String repeat, String? sound) async {
    var d = tz.TZDateTime.from(when, tz.local);
    final now = tz.TZDateTime.now(tz.local);
    DateTimeComponents? m;
    if (repeat == 'daily') m = DateTimeComponents.time;
    if (repeat == 'weekly') m = DateTimeComponents.dayOfWeekAndTime;
    if (repeat == 'monthly') m = DateTimeComponents.dayOfMonthAndTime;
    if (d.isBefore(now)) {
      if (m == null) return;
      while (d.isBefore(now)) {
        d = repeat == 'daily' ? d.add(const Duration(days: 1))
          : repeat == 'weekly' ? d.add(const Duration(days: 7))
          : tz.TZDateTime(tz.local, d.year, d.month + 1, d.day, d.hour, d.minute);
      }
    }
    await _zoned(id, title, body, d, sound, m);
  }

  static Future<void> scheduleWeekly(int id, String title, String body, int weekday, int h, int m, String? sound) async {
    final now = tz.TZDateTime.now(tz.local);
    var d = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
    while (d.weekday != weekday || d.isBefore(now)) { d = d.add(const Duration(days: 1)); }
    await _zoned(id, title, body, d, sound, DateTimeComponents.dayOfWeekAndTime);
  }

  static Future<void> cancel(int id) => _p.cancel(id);
  static Future<void> cancelAll() => _p.cancelAll();
}
