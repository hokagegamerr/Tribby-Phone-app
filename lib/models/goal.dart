import 'package:hive/hive.dart';

part 'goal.g.dart';

@HiveType(typeId: 1)
class GoalModel extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  double target;

  @HiveField(3)
  double current;

  @HiveField(4)
  DateTime createdAt;

  @HiveField(5) // NEW
  String? emoji;

  GoalModel({
    required this.id,
    required this.name,
    required this.target,
    required this.current,
    required this.createdAt,
    this.emoji,
  });

  double get progress => target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;
  bool get isComplete => target > 0 && current >= target;
}