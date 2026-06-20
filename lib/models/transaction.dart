import 'package:hive/hive.dart';

part 'transaction.g.dart';

@HiveType(typeId: 0)
class TxModel extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String description;

  @HiveField(2)
  double amount; // positive = income, negative = expense

  @HiveField(3)
  String category;

  @HiveField(4)
  DateTime date;

  TxModel({
    required this.id,
    required this.description,
    required this.amount,
    required this.category,
    required this.date,
  });

  bool get isIncome => amount > 0;
  bool get isExpense => amount < 0;
}