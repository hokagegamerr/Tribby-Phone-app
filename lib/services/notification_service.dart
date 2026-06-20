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

    // Generate a unique ID for this notification
    final id = rec.id.hashCode;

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

    // Schedule the notification
    final scheduled = await _notifications.zonedSchedule(
      id,
      '💳 Upcoming: ${rec.description}',
      'Due on ${_formatDate(rec.nextDate)}${rec.amount > 0 ? ' · ${_formatCurrency(rec.amount)}' : ''}',
      tz.TZDateTime.from(notificationDate, tz.local),
      details,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );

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

  /// Check if notification permission is granted (iOS only)
  Future<bool> requestPermission() async {
    final result = await _notifications.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
    return result ?? false;
  }
}