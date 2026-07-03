// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recurring.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class RecurringModelAdapter extends TypeAdapter<RecurringModel> {
  @override
  final int typeId = 3;

  @override
  RecurringModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return RecurringModel(
      id: fields[0] as String,
      description: fields[1] as String,
      amount: fields[2] as double,
      category: fields[3] as String,
      interval: fields[4] as RecurInterval,
      nextDate: fields[5] as DateTime,
      enableNotification: fields[6] as bool,
      notifyDaysBefore: fields[7] as int,
      notificationId: fields[8] as int?,
      oneTime: fields[9] == null ? false : fields[9] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, RecurringModel obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.description)
      ..writeByte(2)
      ..write(obj.amount)
      ..writeByte(3)
      ..write(obj.category)
      ..writeByte(4)
      ..write(obj.interval)
      ..writeByte(5)
      ..write(obj.nextDate)
      ..writeByte(6)
      ..write(obj.enableNotification)
      ..writeByte(7)
      ..write(obj.notifyDaysBefore)
      ..writeByte(8)
      ..write(obj.notificationId)
      ..writeByte(9)
      ..write(obj.oneTime);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecurringModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class RecurIntervalAdapter extends TypeAdapter<RecurInterval> {
  @override
  final int typeId = 2;

  @override
  RecurInterval read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return RecurInterval.daily;
      case 1:
        return RecurInterval.weekly;
      case 2:
        return RecurInterval.monthly;
      case 3:
        return RecurInterval.yearly;
      case 4:
        return RecurInterval.semiMonthly;
      case 5:
        return RecurInterval.everyTwoMonths;
      default:
        return RecurInterval.daily;
    }
  }

  @override
  void write(BinaryWriter writer, RecurInterval obj) {
    switch (obj) {
      case RecurInterval.daily:
        writer.writeByte(0);
        break;
      case RecurInterval.weekly:
        writer.writeByte(1);
        break;
      case RecurInterval.monthly:
        writer.writeByte(2);
        break;
      case RecurInterval.yearly:
        writer.writeByte(3);
        break;
      case RecurInterval.semiMonthly:
        writer.writeByte(4);
        break;
      case RecurInterval.everyTwoMonths:
        writer.writeByte(5);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecurIntervalAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
