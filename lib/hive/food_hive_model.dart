import 'package:hive/hive.dart';
import '../core/food_item.dart';

part 'food_hive_model.g.dart';

@HiveType(typeId: 0)
class FoodHive extends HiveObject {
  @HiveField(0)
  String name;

  @HiveField(1)
  int mealTypeIndex; // ✅ enum index

  @HiveField(2)
  int calories;

  @HiveField(3)
  double protein;

  @HiveField(4)
  double carbs;

  @HiveField(5)
  double fats;

  @HiveField(6)
  DateTime time;

  @HiveField(7) // 🆕 5th nutrient
  double fiber;

  @HiveField(8)
  double vitaminA;

  @HiveField(9)
  double vitaminC;

  @HiveField(10)
  double vitaminB6;

  @HiveField(11)
  double calcium;

  @HiveField(12)
  double iron;

  @HiveField(13)
  double potassium;

  @HiveField(14)
  double magnesium;

  @HiveField(15)
  double sodium;

  @HiveField(16)
  double zinc;

  FoodHive({
    required this.name,
    required this.mealTypeIndex,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fats,
    required this.time,
    this.fiber = 0.0, // Default for migration
    this.vitaminA = 0.0,
    this.vitaminC = 0.0,
    this.vitaminB6 = 0.0,
    this.calcium = 0.0,
    this.iron = 0.0,
    this.potassium = 0.0,
    this.magnesium = 0.0,
    this.sodium = 0.0,
    this.zinc = 0.0,
  });

  /// Hive → Core
  FoodItem toFoodItem() {
    return FoodItem(
      name: name,
      mealType: MealType.values[mealTypeIndex],
      calories: calories,
      protein: protein,
      carbs: carbs,
      fats: fats,
      fiber: fiber, // 🆕
      time: time,
      vitaminA: vitaminA,
      vitaminC: vitaminC,
      vitaminB6: vitaminB6,
      calcium: calcium,
      iron: iron,
      potassium: potassium,
      magnesium: magnesium,
      sodium: sodium,
      zinc: zinc,
    );
  }

  /// Core → Hive
  static FoodHive fromFoodItem(FoodItem food) {
    return FoodHive(
      name: food.name,
      mealTypeIndex: food.mealType.index,
      calories: food.calories,
      protein: food.protein,
      carbs: food.carbs,
      fats: food.fats,
      fiber: food.fiber, // 🆕
      time: food.time,
      vitaminA: food.vitaminA,
      vitaminC: food.vitaminC,
      vitaminB6: food.vitaminB6,
      calcium: food.calcium,
      iron: food.iron,
      potassium: food.potassium,
      magnesium: food.magnesium,
      sodium: food.sodium,
      zinc: food.zinc,
    );
  }
}
