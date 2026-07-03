import 'package:hive/hive.dart';

part 'recurring.g.dart';

@HiveType(typeId: 2)
enum RecurInterval {
  @HiveField(0)
  daily,
  @HiveField(1)
  weekly,
  @HiveField(2)
  monthly,
  @HiveField(3)
  yearly,
  @HiveField(4)
  semiMonthly,  // twice a month (e.g., 1st & 15th)
  @HiveField(5)
  everyTwoMonths,
}

extension RecurIntervalLabel on RecurInterval {
  String get label {
    switch (this) {
      case RecurInterval.daily:
        return 'Daily';
      case RecurInterval.weekly:
        return 'Weekly';
      case RecurInterval.monthly:
        return 'Monthly';
      case RecurInterval.yearly:
        return 'Yearly';
      case RecurInterval.semiMonthly:
        return 'Semi-monthly';
      case RecurInterval.everyTwoMonths:
        return 'Every 2 months';
    }
  }
}

@HiveType(typeId: 3)
class RecurringModel extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String description;

  @HiveField(2)
  double amount;

  @HiveField(3)
  String category;

  @HiveField(4)
  RecurInterval interval;

  @HiveField(5)
  DateTime nextDate;

  // Notification settings
  @HiveField(6)
  bool enableNotification;

  @HiveField(7)
  int notifyDaysBefore; // 0, 1, 2, 3, 7, 14

  @HiveField(8)
  int? notificationId; // ID used by local notifications

  // True for a single one-off bill/reminder (no repeat).
  @HiveField(9)
  bool oneTime;

  RecurringModel({
    required this.id,
    required this.description,
    required this.amount,
    required this.category,
    required this.interval,
    required this.nextDate,
    this.enableNotification = false,
    this.notifyDaysBefore = 1,
    this.notificationId,
    this.oneTime = false,
  });

  /// Returns the next occurrence after [date] for this interval.
  static DateTime advance(DateTime date, RecurInterval interval) {
    switch (interval) {
      case RecurInterval.daily:
        return date.add(const Duration(days: 1));
      case RecurInterval.weekly:
        return date.add(const Duration(days: 7));
      case RecurInterval.monthly:
        final day = date.day > 28 ? 28 : date.day;
        int month = date.month + 1;
        int year = date.year;
        if (month > 12) {
          month = 1;
          year += 1;
        }
        return DateTime(year, month, day, date.hour, date.minute, date.second);
      case RecurInterval.semiMonthly:
        // If we're on the 1st, next is 15th. If we're on the 15th, next is 1st of next month.
        if (date.day <= 15) {
          return DateTime(date.year, date.month, 15, date.hour, date.minute, date.second);
        } else {
          int month = date.month + 1;
          int year = date.year;
          if (month > 12) {
            month = 1;
            year += 1;
          }
          return DateTime(year, month, 1, date.hour, date.minute, date.second);
        }
      case RecurInterval.everyTwoMonths:
        int month = date.month + 2;
        int year = date.year;
        if (month > 12) {
          month -= 12;
          year += 1;
        }
        final day = date.day > 28 ? 28 : date.day;
        return DateTime(year, month, day, date.hour, date.minute, date.second);
      case RecurInterval.yearly:
        try {
          return DateTime(date.year + 1, date.month, date.day, date.hour, date.minute, date.second);
        } catch (_) {
          return DateTime(date.year + 1, date.month, 28, date.hour, date.minute, date.second);
        }
    }
  }

  // Helper: get the notification date (the date when the user should be notified)
  DateTime get notificationDate {
    return nextDate.subtract(Duration(days: notifyDaysBefore));
  }
}