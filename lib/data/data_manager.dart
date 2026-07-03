import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction.dart';
import '../models/goal.dart';
import '../models/recurring.dart';
import '../theme.dart';
import '../services/notification_service.dart';

// Existing expense categories
const List<String> defaultExpenseCategories = [
  'Food', 'Bills', 'Transport', 'Shopping', 'Entertainment', 'Health', 'Other'
];

// Income categories
const List<String> defaultIncomeCategories = [
  'Salary', 'Freelance', 'Investment', 'Business', 'Gift', 'Refund', 'Other Income'
];

class DataManager extends ChangeNotifier {
  static const _txBox = 'transactions';
  static const _goalBox = 'goals';
  static const _recurringBox = 'recurring';
  static const _settingsBox = 'settings';
  static const _uuid = Uuid();

  late Box<TxModel> transactions;
  late Box<GoalModel> goals;
  late Box<RecurringModel> recurring;
  late Box settings;

  final NotificationService _notificationService = NotificationService();

  static Future<void> init() async {
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(TxModelAdapter());
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(GoalModelAdapter());
    if (!Hive.isAdapterRegistered(2)) Hive.registerAdapter(RecurIntervalAdapter());
    if (!Hive.isAdapterRegistered(3)) Hive.registerAdapter(RecurringModelAdapter());
    // Initialize notifications
    await NotificationService().init();
  }

  Future<void> open() async {
    transactions = await Hive.openBox<TxModel>(_txBox);
    goals = await Hive.openBox<GoalModel>(_goalBox);
    recurring = await Hive.openBox<RecurringModel>(_recurringBox);
    settings = await Hive.openBox(_settingsBox);
    _processRecurring();
    notifyListeners();
  }

  // ---------- Settings ----------
  double get budget => (settings.get('budget', defaultValue: 20000.0) as num).toDouble();
  set budget(double value) {
    settings.put('budget', value);
    notifyListeners();
  }

  String get themeName => settings.get('theme', defaultValue: 'dark') as String;
  set themeName(String value) {
    settings.put('theme', value);
    notifyListeners();
  }

  // Default "remind me X days before" for new bills, editable from Settings.
  int get defaultNotifyDaysBefore => (settings.get('defaultNotifyDaysBefore', defaultValue: 1) as num).toInt();
  set defaultNotifyDaysBefore(int value) {
    settings.put('defaultNotifyDaysBefore', value);
    notifyListeners();
  }

  Map<String, double> get categoryBudgets {
    final raw = settings.get('categoryBudgets', defaultValue: <String, double>{});
    return Map<String, double>.from(raw as Map);
  }

  void setCategoryBudget(String category, double amount) {
    final map = categoryBudgets;
    if (amount <= 0) map.remove(category); else map[category] = amount;
    settings.put('categoryBudgets', map);
    notifyListeners();
  }

  // ---------- Manual spent (expense only) ----------
  Map<String, double> get categoryManualSpent {
    final raw = settings.get('categoryManualSpent', defaultValue: <String, double>{});
    return Map<String, double>.from(raw as Map);
  }

  void setCategoryManualSpent(String category, double amount) {
    final map = categoryManualSpent;
    if (amount <= 0) map.remove(category); else map[category] = amount;
    settings.put('categoryManualSpent', map);
    notifyListeners();
  }

  // ---------- Hidden expense categories ----------
  List<String> get hiddenExpenseCategories {
    final raw = settings.get('hiddenExpenseCategories', defaultValue: <String>[]);
    return List<String>.from(raw);
  }

  void hideExpenseCategory(String category) {
    final list = hiddenExpenseCategories;
    if (!list.contains(category)) {
      list.add(category);
      settings.put('hiddenExpenseCategories', list);
      notifyListeners();
    }
  }

  void unhideExpenseCategory(String category) {
    final list = hiddenExpenseCategories.where((c) => c != category).toList();
    settings.put('hiddenExpenseCategories', list);
    notifyListeners();
  }

  // ---------- Custom expense categories ----------
  List<Map<String, String>> get customExpenseCategories {
    final raw = settings.get('customExpenseCategories', defaultValue: <Map<String, String>>[]);
    return List<Map<String, String>>.from(raw);
  }

  void addCustomExpenseCategory(String name, String emoji) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final list = customExpenseCategories;
    // Dedupe case-insensitively so "Food" and "food" can't both exist.
    if (list.any((e) => (e['name'] ?? '').toLowerCase() == trimmed.toLowerCase())) return;
    if (defaultExpenseCategories.any((c) => c.toLowerCase() == trimmed.toLowerCase())) return;
    if (hiddenExpenseCategories.contains(trimmed)) unhideExpenseCategory(trimmed);
    list.add({'name': trimmed, 'emoji': emoji});
    settings.put('customExpenseCategories', list);
    notifyListeners();
  }

  void removeCustomExpenseCategory(String name) {
    final list = customExpenseCategories.where((e) => e['name'] != name).toList();
    settings.put('customExpenseCategories', list);
    notifyListeners();
  }

  // ---------- Income categories (separate) ----------
  List<String> get hiddenIncomeCategories {
    final raw = settings.get('hiddenIncomeCategories', defaultValue: <String>[]);
    return List<String>.from(raw);
  }

  void hideIncomeCategory(String category) {
    final list = hiddenIncomeCategories;
    if (!list.contains(category)) {
      list.add(category);
      settings.put('hiddenIncomeCategories', list);
      notifyListeners();
    }
  }

  void unhideIncomeCategory(String category) {
    final list = hiddenIncomeCategories.where((c) => c != category).toList();
    settings.put('hiddenIncomeCategories', list);
    notifyListeners();
  }

  List<Map<String, String>> get customIncomeCategories {
    final raw = settings.get('customIncomeCategories', defaultValue: <Map<String, String>>[]);
    return List<Map<String, String>>.from(raw);
  }

  void addCustomIncomeCategory(String name, String emoji) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final list = customIncomeCategories;
    if (list.any((e) => (e['name'] ?? '').toLowerCase() == trimmed.toLowerCase())) return;
    if (defaultIncomeCategories.any((c) => c.toLowerCase() == trimmed.toLowerCase())) return;
    if (hiddenIncomeCategories.contains(trimmed)) unhideIncomeCategory(trimmed);
    list.add({'name': trimmed, 'emoji': emoji});
    settings.put('customIncomeCategories', list);
    notifyListeners();
  }

  void removeCustomIncomeCategory(String name) {
    final list = customIncomeCategories.where((e) => e['name'] != name).toList();
    settings.put('customIncomeCategories', list);
    notifyListeners();
  }

  // ---------- Category getters (expense vs income) ----------
  List<String> expenseCategories() {
    final cats = <String>{...defaultExpenseCategories};
    for (final t in transactions.values) {
      if (t.amount < 0) cats.add(t.category);
    }
    for (final c in customExpenseCategories) cats.add(c['name']!);
    final hidden = hiddenExpenseCategories.toSet();
    return cats.where((cat) => !hidden.contains(cat)).toList()..sort();
  }

  List<String> incomeCategories() {
    final cats = <String>{...defaultIncomeCategories};
    for (final t in transactions.values) {
      if (t.amount > 0) cats.add(t.category);
    }
    for (final c in customIncomeCategories) cats.add(c['name']!);
    final hidden = hiddenIncomeCategories.toSet();
    return cats.where((cat) => !hidden.contains(cat)).toList()..sort();
  }

  // Helper: get emoji for a category (checks both)
  String getCategoryEmoji(String category) {
    for (final c in customExpenseCategories) {
      if (c['name'] == category) return c['emoji'] ?? '📦';
    }
    for (final c in customIncomeCategories) {
      if (c['name'] == category) return c['emoji'] ?? '📦';
    }
    return categoryEmoji(category);
  }

  // ---------- Transactions ----------
  Future<void> addTransaction({required String description, required double amount, required String category, DateTime? date}) async {
    await transactions.add(TxModel(id: _uuid.v4(), description: description, amount: amount, category: category, date: date ?? DateTime.now()));
    notifyListeners();
  }

  Future<void> updateTransaction(TxModel tx, {required String description, required double amount, required String category}) async {
    tx.description = description; tx.amount = amount; tx.category = category;
    await tx.save();
    notifyListeners();
  }

  Future<void> deleteTransaction(TxModel tx) async {
    await tx.delete();
    notifyListeners();
  }

  Future<void> clearTransactions() async {
    await transactions.clear();
    notifyListeners();
  }

  Future<void> clearGoals() async {
    await goals.clear();
    notifyListeners();
  }

  Future<void> clearRecurring() async {
    for (final r in recurring.values.toList()) {
      await _notificationService.cancelNotification(r);
    }
    await recurring.clear();
    notifyListeners();
  }

  // ---------- Goals ----------
  Future<void> addGoal(String name, double target, {String? emoji}) async {
    await goals.add(GoalModel(
      id: _uuid.v4(),
      name: name,
      target: target,
      current: 0,
      createdAt: DateTime.now(),
      emoji: emoji,
    ));
    notifyListeners();
  }

  Future<void> setGoalProgress(GoalModel goal, double newCurrent) async {
    goal.current = newCurrent.clamp(0.0, goal.target);
    await goal.save();
    notifyListeners();
  }

  Future<void> updateGoalProgress(GoalModel goal, double delta) async {
    goal.current = (goal.current + delta).clamp(0.0, goal.target);
    await goal.save();
    notifyListeners();
  }

  Future<void> deleteGoal(GoalModel goal) async {
    await goal.delete();
    notifyListeners();
  }

  // ---------- Recurring (with notifications) ----------
  Future<void> addRecurring({
    required String description,
    required double amount,
    required String category,
    required RecurInterval interval,
    required DateTime nextDate,
    bool enableNotification = false,
    int notifyDaysBefore = 1,
    bool oneTime = false,
  }) async {
    final id = _uuid.v4();
    final rec = RecurringModel(
      id: id,
      description: description,
      amount: amount,
      category: category,
      interval: interval,
      nextDate: nextDate,
      enableNotification: enableNotification,
      notifyDaysBefore: notifyDaysBefore,
      oneTime: oneTime,
    );
    await recurring.add(rec);
    // Schedule notification if enabled
    if (enableNotification) {
      await _notificationService.scheduleNotification(rec);
    }
    notifyListeners();
  }

  Future<void> updateRecurring(RecurringModel rec, {
    String? description,
    double? amount,
    String? category,
    RecurInterval? interval,
    DateTime? nextDate,
    bool? enableNotification,
    int? notifyDaysBefore,
    bool? oneTime,
  }) async {
    if (description != null) rec.description = description;
    if (amount != null) rec.amount = amount;
    if (category != null) rec.category = category;
    if (interval != null) rec.interval = interval;
    if (nextDate != null) rec.nextDate = nextDate;
    if (enableNotification != null) rec.enableNotification = enableNotification;
    if (notifyDaysBefore != null) rec.notifyDaysBefore = notifyDaysBefore;
    if (oneTime != null) rec.oneTime = oneTime;

    await rec.save();
    // Reschedule notification
    if (rec.enableNotification) {
      await _notificationService.scheduleNotification(rec);
    } else {
      await _notificationService.cancelNotification(rec);
    }
    notifyListeners();
  }

  Future<void> deleteRecurring(RecurringModel rec) async {
    // Cancel notification before deleting
    await _notificationService.cancelNotification(rec);
    await rec.delete();
    notifyListeners();
  }

  void _processRecurring() {
    final now = DateTime.now();
    bool changed = false;
    final toRemove = <RecurringModel>[];
    for (final r in recurring.values.toList()) {
      if (r.oneTime) {
        // One-off bill: post it once it's due, then remove it from the list.
        if (!r.nextDate.isAfter(now)) {
          transactions.add(TxModel(id: _uuid.v4(), description: r.description, amount: r.amount, category: r.category, date: r.nextDate));
          toRemove.add(r);
          changed = true;
        }
        continue;
      }
      var next = r.nextDate;
      bool advanced = false;
      while (!next.isAfter(now)) {
        transactions.add(TxModel(id: _uuid.v4(), description: r.description, amount: r.amount, category: r.category, date: next));
        next = RecurringModel.advance(next, r.interval);
        changed = true;
        advanced = true;
      }
      if (advanced) {
        r.nextDate = next;
        r.save();
        // Reschedule notification for the new date
        if (r.enableNotification) {
          _notificationService.scheduleNotification(r);
        }
      }
    }
    for (final r in toRemove) {
      _notificationService.cancelNotification(r);
      r.delete();
    }
    if (changed) notifyListeners();
  }

  // ---------- Aggregations ----------
  double totalIncome() => transactions.values.where((t) => t.amount > 0).fold(0.0, (sum, t) => sum + t.amount);
  double totalExpenses() => transactions.values.where((t) => t.amount < 0).fold(0.0, (sum, t) => sum + t.amount.abs());
  double balance() => totalIncome() - totalExpenses();

  List<MonthlyTotal> monthlyTotals({int months = 6}) {
    final map = <String, MonthlyTotal>{};
    for (final t in transactions.values) {
      final key = '${t.date.year}-${t.date.month}';
      final entry = map.putIfAbsent(key, () => MonthlyTotal(year: t.date.year, month: t.date.month, income: 0, expense: 0));
      if (t.amount > 0) entry.income += t.amount; else entry.expense += t.amount.abs();
    }
    return (map.values.toList()..sort((a, b) => (a.year * 12 + a.month).compareTo(b.year * 12 + b.month))).take(months).toList();
  }

  Map<String, double> spendingByCategoryThisMonth() {
    final now = DateTime.now();
    final totals = <String, double>{};
    for (final t in transactions.values) {
      if (t.amount < 0 && t.date.year == now.year && t.date.month == now.month) {
        totals[t.category] = (totals[t.category] ?? 0) + t.amount.abs();
      }
    }
    for (final entry in categoryManualSpent.entries) {
      totals[entry.key] = (totals[entry.key] ?? 0) + entry.value;
    }
    return totals;
  }
}

class MonthlyTotal {
  final int year, month;
  double income, expense;
  MonthlyTotal({required this.year, required this.month, required this.income, required this.expense});
  String get label => ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][month-1];
}