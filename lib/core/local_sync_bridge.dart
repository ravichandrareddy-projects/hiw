// lib/core/local_sync_bridge.dart
// Synchronizes widget-committed SQLite WAL meals, water, and rewards into the
// existing Flutter Hive-backed stores (NutritionStore, HistoryStore, WaterStore,
// AvatarStore, ProgressionEngine) EXACTLY ONCE per operation ID.
//
// IMPORTANT: Routes meals through the LOCKED golden AvatarLogic.calculateHealthEnergy
// -> AvatarStore().applyHealthEnergy (Health +3.2, Energy base +3.85 [100/26 meals/wk],
// daily Dinner/20:30 bonus +10/+5/-5) and water through the LOCKED 60-minute hourly
// WaterStore -> AvatarStore().addStaminaFromWater (+1.0 stamina, cap 16/day).
import 'package:shared_preferences/shared_preferences.dart';
import '../avatar/avatar_logic.dart';
import '../avatar/avatar_store.dart';
import 'food_item.dart';
import 'health_engine.dart';
import 'history_store.dart';
import 'local_log_store.dart';
import 'nutrition_store.dart';
import 'progression_engine.dart';
import 'water_store.dart';

class LocalSyncBridge {
  static const String _syncedOpsKey = 'hiw_synced_sqlite_op_ids_v1';
  static bool _syncing = false;

  static Future<Set<String>> _loadSyncedIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_syncedOpsKey) ?? const []).toSet();
  }

  static Future<void> _saveSyncedIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final list = ids.toList();
    final trimmed =
        list.length > 500 ? list.sublist(list.length - 500) : list;
    await prefs.setStringList(_syncedOpsKey, trimmed);
  }

  /// Mark an app-originated commit as already mirrored into Hive/Avatar/XP
  /// so subsequent SQLite sync passes never duplicate it.
  static Future<void> markOpSynced(String opId) async {
    if (opId.isEmpty) return;
    final ids = await _loadSyncedIds();
    if (ids.add(opId)) {
      await _saveSyncedIds(ids);
    }
  }

  static int _mealIndexFor(MealType t) {
    switch (t) {
      case MealType.breakfast:
        return 0;
      case MealType.lunch:
        return 1;
      case MealType.snack:
        return 2;
      case MealType.dinner:
      case MealType.lateNight:
        return 3;
    }
  }

  /// Pulls any widget-confirmed meals AND water entries for [dateKey] into
  /// NutritionStore, HistoryStore, WaterStore, AvatarStore (using the LOCKED
  /// original weekly AvatarLogic), and ProgressionEngine — idempotently!
  /// Returns the number of newly synced operations.
  static Future<int> syncTodayFromSqlite({String? dateKey}) async {
    if (_syncing) return 0;
    _syncing = true;
    int syncedCount = 0;
    try {
      final key = dateKey ?? LocalLogStore.todayKey();
      final data = await LocalLogStore().getEntriesForDate(key);
      final meals = (data['meals'] as List?) ?? const [];
      final waters = (data['waters'] as List?) ?? const [];
      if (meals.isEmpty && waters.isEmpty) return 0;

      final synced = await _loadSyncedIds();
      var dirty = false;
      final targetKcal = NutritionStore().dailyTargetCalories > 0
          ? NutritionStore().dailyTargetCalories
          : 2000;

      // 1. Sync meals (oldest first so daily bonus triggers in chronological order)
      for (final rawMeal in meals.reversed) {
        if (rawMeal is! Map) continue;
        final opId = (rawMeal['opId'] as String?) ?? '';
        if (opId.isEmpty || synced.contains(opId)) continue;

        final mealTypeStr = (rawMeal['mealType'] as String?) ?? 'snack';
        final mealType = MealType.values.firstWhere(
          (m) => m.name.toLowerCase() == mealTypeStr.toLowerCase(),
          orElse: () => MealType.dinner,
        );
        final loggedAtUtc = (rawMeal['loggedAtUtc'] as String?) ?? '';
        final time = DateTime.tryParse(loggedAtUtc)?.toLocal() ?? DateTime.now();
        final items = (rawMeal['items'] as List?) ?? const [];

        for (final rawItem in items) {
          if (rawItem is! Map) continue;
          final prot = (rawItem['protein'] as num?)?.toDouble() ?? 0.0;
          final food = FoodItem(
            name: (rawItem['name'] as String?) ?? 'Food',
            mealType: mealType,
            calories: (rawItem['calories'] as num?)?.toInt() ?? 0,
            protein: prot,
            carbs: (rawItem['carbs'] as num?)?.toDouble() ?? 0.0,
            fats: (rawItem['fats'] as num?)?.toDouble() ?? 0.0,
            fiber: (rawItem['fiber'] as num?)?.toDouble() ?? 0.0,
            time: time,
          );
          NutritionStore().addFood(food);
          HistoryStore().addFood(food);
          try {
            HealthEngine().applyFood(food);
          } catch (_) {}
        }

        // Apply LOCKED original golden weekly Health + Energy + Dinner bonus.
        if (items.isNotEmpty) {
          try {
            final quality = mealType == MealType.lateNight
                ? FoodQuality.junk
                : FoodQuality.healthy;
            final delta = AvatarLogic.calculateHealthEnergy(
              mealQuality: quality,
              totalDailyCalories: NutritionStore().totalCalories,
              targetCalories: targetKcal,
              weeklyJunkCount: AvatarStore().weeklyJunkCount,
              mealIndex: _mealIndexFor(mealType),
              currentTime: time,
            );
            AvatarStore().applyHealthEnergy(
              healthDelta: delta.healthDelta,
              energyBase: delta.energyBase,
              energyBonus: delta.energyBonus,
              isBonusEligible: delta.isBonusEligible,
              junkConsumed: delta.junkConsumed,
            );
          } catch (_) {}
          try {
            await ProgressionEngine().awardXP(
              20,
              title: 'Meal Logged (${mealType.name})',
              category: 'meal',
            );
          } catch (_) {}
        }

        synced.add(opId);
        dirty = true;
        syncedCount++;
      }

      // 2. Sync widget-logged water entries (respecting LOCKED 60m cooldown / 16 cap)
      final waterStore = WaterStore();
      await waterStore.init();
      for (final rawWater in waters.reversed) {
        if (rawWater is! Map) continue;
        final opId = (rawWater['opId'] as String?) ?? '';
        final source = (rawWater['source'] as String?) ?? '';
        // Only mirror widget/external water logs — app-originated logs already updated WaterStore & AvatarStore.
        if (source.startsWith('app')) continue;
        // Note: a voice bundle containing BOTH food and water shares opId;
        // track water sync with a distinct suffix so bundle water also syncs!
        final waterSyncKey = '$opId#water';
        if (opId.isEmpty ||
            synced.contains(waterSyncKey) ||
            (synced.contains(opId) && source != 'widget_voice')) {
          continue;
        }

        final loggedAtUtc = (rawWater['loggedAtUtc'] as String?) ?? '';
        final time = DateTime.tryParse(loggedAtUtc)?.toLocal() ?? DateTime.now();
        final rewarded = await waterStore.recordExternalRewardTick(at: time);
        if (rewarded) {
          try {
            AvatarStore().addStaminaFromWater();
          } catch (_) {}
          try {
            await ProgressionEngine().awardXP(
              10,
              title: 'Hydrated (+1 Glass)',
              category: 'water',
            );
          } catch (_) {}
        }

        synced.add(waterSyncKey);
        dirty = true;
        syncedCount++;
      }

      if (dirty) {
        await _saveSyncedIds(synced);
      }
    } catch (_) {
      // Never block UI rendering on sync failure.
    } finally {
      _syncing = false;
    }
    return syncedCount;
  }
}
