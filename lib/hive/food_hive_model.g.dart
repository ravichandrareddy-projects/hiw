// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'food_hive_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class FoodHiveAdapter extends TypeAdapter<FoodHive> {
  @override
  final int typeId = 0;

  @override
  FoodHive read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return FoodHive(
      name: fields[0] as String,
      mealTypeIndex: fields[1] as int,
      calories: fields[2] as int,
      protein: fields[3] as double,
      carbs: fields[4] as double,
      fats: fields[5] as double,
      time: fields[6] as DateTime,
      fiber: fields[7] as double? ?? 0.0,
      vitaminA: fields[8] as double? ?? 0.0,
      vitaminC: fields[9] as double? ?? 0.0,
      vitaminB6: fields[10] as double? ?? 0.0,
      calcium: fields[11] as double? ?? 0.0,
      iron: fields[12] as double? ?? 0.0,
      potassium: fields[13] as double? ?? 0.0,
      magnesium: fields[14] as double? ?? 0.0,
      sodium: fields[15] as double? ?? 0.0,
      zinc: fields[16] as double? ?? 0.0,
    );
  }

  @override
  void write(BinaryWriter writer, FoodHive obj) {
    writer
      ..writeByte(17)
      ..writeByte(0)
      ..write(obj.name)
      ..writeByte(1)
      ..write(obj.mealTypeIndex)
      ..writeByte(2)
      ..write(obj.calories)
      ..writeByte(3)
      ..write(obj.protein)
      ..writeByte(4)
      ..write(obj.carbs)
      ..writeByte(5)
      ..write(obj.fats)
      ..writeByte(6)
      ..write(obj.time)
      ..writeByte(7)
      ..write(obj.fiber)
      ..writeByte(8)
      ..write(obj.vitaminA)
      ..writeByte(9)
      ..write(obj.vitaminC)
      ..writeByte(10)
      ..write(obj.vitaminB6)
      ..writeByte(11)
      ..write(obj.calcium)
      ..writeByte(12)
      ..write(obj.iron)
      ..writeByte(13)
      ..write(obj.potassium)
      ..writeByte(14)
      ..write(obj.magnesium)
      ..writeByte(15)
      ..write(obj.sodium)
      ..writeByte(16)
      ..write(obj.zinc);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FoodHiveAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
