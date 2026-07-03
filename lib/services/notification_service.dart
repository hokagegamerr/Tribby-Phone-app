import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import '../models/recurring.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    // Initialize timezone
    tz.initializeTimeZones();

    // Android initialization
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(android: android, iOS: ios);
    await _notifications.initialize(settings);

    // Permissions were never actually requested anywhere in the app, so on
    // Android 13+ (POST_NOTIFICATIONS) and iOS the app never had permission
    // to show notifications at all — every scheduled reminder silently
    // failed. Request them right after init.
    await requestPermission();
  }

  /// Schedule a notification for a recurring item
  Future<void> scheduleNotification(RecurringModel rec) async {
    // Cancel existing notification first
    await cancelNotification(rec);

    if (!rec.enableNotification) return;

    final notificationDate = rec.notificationDate;
    if (notificationDate.isBefore(DateTime.now())) {
      // If the notification date is in the past, don't schedule it
      // The _processRecurring method will advance the date and re-schedule
      return;
    }

    // Generate a unique ID for this notification.
    // Android notification/alarm IDs need to fit in a 32-bit signed int.
    // `String.hashCode` can return a much larger value on the VM, which
    // made zonedSchedule silently fail (or throw) for some items. Mask it
    // down to a safe 31-bit positive range.
    final id = rec.id.hashCode & 0x7FFFFFFF;

    // Create the notification details
    const androidDetails = AndroidNotificationDetails(
      'recurring_channel',
      'Recurring Bills',
      channelDescription: 'Notifications for upcoming bills and recurring payments',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    final title = '💳 Upcoming: ${rec.description}';
    final body = 'Due on ${_formatDate(rec.nextDate)}${rec.amount > 0 ? ' · ${_formatCurrency(rec.amount)}' : ''}';
    final scheduledDate = tz.TZDateTime.from(notificationDate, tz.local);

    // If the user hasn't granted the "Alarms & reminders" permission
    // (Android 12+), scheduling with an exact mode throws instead of
    // failing gracefully. Fall back to an inexact schedule rather than
    // silently dropping the reminder.
    try {
      await _notifications.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        details,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (_) {
      await _notifications.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        details,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }

    // Store the notification ID in the model
    if (rec.notificationId == null || rec.notificationId != id) {
      rec.notificationId = id;
      await rec.save();
    }
  }

  /// Cancel a notification for a recurring item
  Future<void> cancelNotification(RecurringModel rec) async {
    if (rec.notificationId != null) {
      await _notifications.cancel(rec.notificationId!);
      rec.notificationId = null;
      await rec.save();
    }
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  /// Format date for notification text
  String _formatDate(DateTime date) {
    return '${date.month}/${date.day}/${date.year}';
  }

  /// Format currency for notification text
  String _formatCurrency(double amount) {
    return '₱${amount.abs().toStringAsFixed(2)}';
  }

  /// Requests whatever runtime permissions are needed to actually deliver
  /// notifications on this platform. Safe to call multiple times.
  Future<bool> requestPermission() async {
    // Android 13+ requires runtime POST_NOTIFICATIONS permission, and
    // exact-time scheduling requires the separate "Alarms & reminders"
    // permission on Android 12+. Neither was ever requested before, which
    // is the main reason reminders never actually showed up.
    final androidImpl = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      final notifGranted = await androidImpl.requestNotificationsPermission();
      await androidImpl.requestExactAlarmsPermission();
      if (notifGranted == false) return false;
    }

    final iosImpl = _notifications.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (iosImpl != null) {
      final result = await iosImpl.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return result ?? false;
    }

    return true;
  }
}