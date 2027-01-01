// lib/core/local_sync_bridge.dart
// Synchronizes widget-committed SQLite WAL meals/water/rewards into the
// existing Flutter Hive-backed stores (NutritionStore, HistoryStore,
// AvatarStore, ProgressionEngine) EXACTLY ONCE per operation ID.
//
// Fixes the root cause where widget-confirmed meals updated daily calories
// on the home screen while Dinner/Lunch/Breakfast/Snack, History, and Avatar
// stayed empty.
import 'package:shared_preferences/shared_preferences.dart';
import '../avatar/avatar_store.dart';
import 'food_item.dart';
import 'health_engine.dart';
import 'history_store.dart';
import 'local_log_store.dart';
import 'nutrition_store.dart';
import 'progression_engine.dart';

class LocalSyncBridge {
  static const String _syncedOpsKey = 'hiw_synced_sqlite_op_ids_v1';
  static bool _syncing = false;

  static Future<Set<String>> _loadSyncedIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_syncedOpsKey) ?? const []).toSet();
  }

  static Future<void> _saveSyncedIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    // Bound growth cleanly while retaining recent history (last 500 ops).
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

  /// Pulls any widget-confirmed meals for [dateKey] into NutritionStore
  /// (populating Dinner/Lunch/Breakfast/Snack + full kcal/P/C/F/Fiber),
  /// HistoryStore, AvatarStore, and ProgressionEngine — idempotently!
  /// Returns the number of newly synced meal events.
  static Future<int> syncTodayFromSqlite({String? dateKey}) async {
    if (_syncing) return 0;
    _syncing = true;
    int syncedCount = 0;
    try {
      final key = dateKey ?? LocalLogStore.todayKey();
      final data = await LocalLogStore().getEntriesForDate(key);
      final meals = (data['meals'] as List?) ?? const [];
      if (meals.isEmpty) return 0;

      final synced = await _loadSyncedIds();
      var dirty = false;

      for (final rawMeal in meals) {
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

        double totalProtein = 0;
        for (final rawItem in items) {
          if (rawItem is! Map) continue;
          final prot = (rawItem['protein'] as num?)?.toDouble() ?? 0.0;
          totalProtein += prot;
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

        // Mirror widget reward once per meal event (matches HiwLocalDb reward_ledger).
        if (items.isNotEmpty) {
          try {
            AvatarStore().addStats(
              h: mealType == MealType.lateNight ? -2.0 : 1.5,
              e: mealType == MealType.lateNight ? -2.0 : 2.0,
              s: totalProtein >= 15.0 ? 1.0 : 0.0,
            );
          } catch (_) {}
          try {
            await ProgressionEngine().awardXP(
              10,
              title: 'Voice meal log (${mealType.name})',
              category: 'meal',
            );
          } catch (_) {}
        }

        synced.add(opId);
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
