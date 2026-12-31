// nutrition_store.dart
import 'package:hive/hive.dart';
import '../config/app_flavor.dart';
import 'food_item.dart';
import '../hive/food_hive_model.dart';
import '../services/cloud_sync_service.dart';

class NutritionStore {
  static final NutritionStore _instance = NutritionStore._internal();
  factory NutritionStore() => _instance;

  NutritionStore._internal() {
    // 🔥 OPEN META DATA FIRST
    _metaBox = Hive.box('metaBox');

    // 🔥 RESTORE FINAL DAILY CALORIES
    _dailyTargetCalories = _metaBox.get(
      'dailyTargetCalories',
      defaultValue: -1,
    );

    // 🔥 LOAD TODAY FOOD DATA
    _loadTargets();
    _loadFromHive();
  }

  // =============================
  // HIVE BOXES
  // =============================
  late Box<FoodHive> _foodBox;
  late Box _metaBox;

  // =============================
  // TODAY FOOD DATA
  // =============================
  final List<FoodItem> _todayFoods = [];

  int totalCalories = 0;
  double totalProtein = 0;
  double totalCarbs = 0;
  double totalFats = 0;

  // =============================
  // FINAL DAILY TARGET CALORIES
  // =============================
  int _dailyTargetCalories = -1;

  int get dailyTargetCalories => _dailyTargetCalories;

  /// 🔒 FINAL SET (ONLY CHANGES WHEN USER EDITS PROFILE)
  void setDailyTargetCalories(int calories) {
    _dailyTargetCalories = calories;
    _metaBox.put('dailyTargetCalories', calories);
    _pushTargets();
  }

  // =============================
  // PERSONALIZED TARGETS (onboarding / profile, metaBox)
  // =============================
  int _proteinTargetG = -1;
  int _fiberTargetG = -1;
  int _hydrationTargetMl = -1;

  int get proteinTargetG => _proteinTargetG;
  int get fiberTargetG => _fiberTargetG;
  int get hydrationTargetMl => _hydrationTargetMl;

  void setProteinTargetG(int v) {
    _proteinTargetG = v;
    _metaBox.put('proteinTargetG', v);
    _pushTargets();
  }

  void setFiberTargetG(int v) {
    _fiberTargetG = v;
    _metaBox.put('fiberTargetG', v);
    _pushTargets();
  }

  void setHydrationTargetMl(int v) {
    _hydrationTargetMl = v;
    _metaBox.put('hydrationTargetMl', v);
    _pushTargets();
  }

  /// Best-effort cloud mirror of targets — disabled when LOCAL_ONLY is true.
  void _pushTargets() {
    if (AppFlavor.localOnly) return;
    CloudSyncService().syncUserProfile(
      dailyCalories:
          _dailyTargetCalories > 0 ? _dailyTargetCalories : null,
      waterGoalMl: _hydrationTargetMl > 0 ? _hydrationTargetMl : null,
    );
  }

  void _loadTargets() {
    _proteinTargetG = _metaBox.get('proteinTargetG', defaultValue: -1);
    _fiberTargetG = _metaBox.get('fiberTargetG', defaultValue: -1);
    _hydrationTargetMl =
        _metaBox.get('hydrationTargetMl', defaultValue: -1);
  }

  // =============================
  // LOAD TODAY DATA FROM HIVE
  // =============================
  void _loadFromHive() {
    _foodBox = Hive.box<FoodHive>('foodBox');

    _todayFoods.clear();
    totalCalories = 0;
    totalProtein = 0;
    totalCarbs = 0;
    totalFats = 0;

    final now = DateTime.now();

    for (final hiveFood in _foodBox.values) {
      final food = hiveFood.toFoodItem();

      // ❌ IGNORE OLD DAY FOOD
      if (!_isSameDay(food.time, now)) continue;

      _todayFoods.add(food);
      totalCalories += food.calories;
      totalProtein += food.protein;
      totalCarbs += food.carbs;
      totalFats += food.fats;
    }

    // Do NOT delete previous days' records from Hive (PRD §7: preserve history
    // for durable migration and undo). Only today's items stay in _todayFoods.
  }

  // =============================
  // ADD FOOD
  // =============================
  void addFood(FoodItem food) {
    final now = DateTime.now();

    // 🔁 DAY CHANGED WHILE APP OPEN
    if (!_isSameDay(food.time, now)) {
      resetDay();
    }

    _todayFoods.add(food);
    totalCalories += food.calories;
    totalProtein += food.protein;
    totalCarbs += food.carbs;
    totalFats += food.fats;

    _foodBox.add(FoodHive.fromFoodItem(food));

    // Best-effort cloud mirror — disabled when LOCAL_ONLY is true.
    if (!AppFlavor.localOnly) {
      CloudSyncService().syncMealLog(
        foodName: food.name,
        calories: food.calories,
        protein: food.protein,
        carbs: food.carbs,
        fats: food.fats,
        mealType: food.mealType.name,
      );
    }
  }

  List<FoodItem> get todayFoods => List.unmodifiable(_todayFoods);

  // =============================
  // RESET DAY
  // =============================
  void resetDay() {
    _todayFoods.clear();
    totalCalories = 0;
    totalProtein = 0;
    totalCarbs = 0;
    totalFats = 0;
  }

  // =============================
  // HELPERS
  // =============================
  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day;
  }
}
