import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Schedules expiry reminders on the device itself (no server needed).
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'expiry_reminders',
      'Expiry reminders',
      channelDescription: 'Reminders before pantry items expire',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _plugin.initialize(settings: settings);
      _ready = true;
    } catch (e) {
      debugPrint('Notification init failed: $e');
    }
  }

  /// Asks for permission on Android 13+. Returns true if allowed.
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? false;
    } catch (e) {
      debugPrint('Notification permission failed: $e');
      return false;
    }
  }

  /// Stable numeric id from an ingredient id (FNV-1a hash).
  static int idFor(String key) {
    var hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }

  /// Schedules a reminder at 9:00 AM, [daysBefore] days before expiry.
  /// If that moment has passed and [soonIfPast] is true (a newly added item),
  /// the reminder is shown in one minute instead. Returns the scheduled time.
  Future<DateTime?> scheduleExpiryReminder({
    required String ingredientId,
    required String name,
    required DateTime expiryDate,
    required int daysBefore,
    bool soonIfPast = false,
  }) async {
    if (!_ready) return null;
    final now = DateTime.now();
    final expiryDay = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    if (expiryDay.isBefore(DateTime(now.year, now.month, now.day))) return null;

    var when = DateTime(expiryDay.year, expiryDay.month, expiryDay.day - daysBefore, 9);
    if (when.isBefore(now)) {
      if (!soonIfPast) return null;
      when = now.add(const Duration(minutes: 1));
    }

    final daysLeft = expiryDay.difference(DateTime(when.year, when.month, when.day)).inDays;
    final body = daysLeft <= 0
        ? '$name expires today. Use it in a recipe before it goes to waste!'
        : '$name expires in $daysLeft day${daysLeft == 1 ? '' : 's'}. Plan a meal with it!';

    try {
      await _plugin.zonedSchedule(
        id: idFor(ingredientId),
        title: 'Use it soon: $name',
        body: body,
        // TZDateTime.from keeps the exact moment, whatever the device time zone.
        scheduledDate: tz.TZDateTime.from(when, tz.local),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
      return when;
    } catch (e) {
      debugPrint('Scheduling failed: $e');
      return null;
    }
  }

  Future<void> cancel(String ingredientId) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: idFor(ingredientId));
    } catch (e) {
      debugPrint('Cancel failed: $e');
    }
  }

  Future<void> cancelAll() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('Cancel all failed: $e');
    }
  }

  Future<void> showTestNotification() async {
    if (!_ready) return;
    await _plugin.show(
      id: 1,
      title: 'PantryPal reminders are on 🎉',
      body: 'You will be reminded before your ingredients expire.',
      notificationDetails: _details,
    );
  }
}
