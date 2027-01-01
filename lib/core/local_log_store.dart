// lib/core/local_log_store.dart
// Single authoritative local-write API backed by native Kotlin SQLite WAL (HiwLocalDb)
// + lazy read-only 3.5M global FTS4 index (GlobalFoodIndexDb).
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../config/app_flavor.dart';

class CommitResult {
  final bool applied;
  final bool alreadyApplied;
  final String opId;
  final int revision;
  final int totalCalories;
  final double totalProtein;
  final int volumeMl;
  final double healthDelta;
  final double energyDelta;
  final double staminaDelta;
  final int xpDelta;

  const CommitResult({
    required this.applied,
    required this.alreadyApplied,
    required this.opId,
    required this.revision,
    this.totalCalories = 0,
    this.totalProtein = 0,
    this.volumeMl = 0,
    this.healthDelta = 0,
    this.energyDelta = 0,
    this.staminaDelta = 0,
    this.xpDelta = 0,
  });

  factory CommitResult.fromMap(Map<dynamic, dynamic> m) => CommitResult(
        applied: m['applied'] == true,
        alreadyApplied: m['alreadyApplied'] == true,
        opId: (m['opId'] as String?) ?? '',
        revision: (m['revision'] as num?)?.toInt() ?? 0,
        totalCalories: (m['totalCalories'] as num?)?.toInt() ?? 0,
        totalProtein: (m['totalProtein'] as num?)?.toDouble() ?? 0,
        volumeMl: (m['volumeMl'] as num?)?.toInt() ?? 0,
        healthDelta: (m['healthDelta'] as num?)?.toDouble() ?? 0,
        energyDelta: (m['energyDelta'] as num?)?.toDouble() ?? 0,
        staminaDelta: (m['staminaDelta'] as num?)?.toDouble() ?? 0,
        xpDelta: (m['xpDelta'] as num?)?.toInt() ?? 0,
      );
}

class UndoResult {
  final bool undone;
  final String opId;
  final double reversedHealthDelta;
  final double reversedEnergyDelta;
  final double reversedStaminaDelta;
  final int reversedXpDelta;

  const UndoResult({
    required this.undone,
    required this.opId,
    this.reversedHealthDelta = 0,
    this.reversedEnergyDelta = 0,
    this.reversedStaminaDelta = 0,
    this.reversedXpDelta = 0,
  });

  factory UndoResult.fromMap(dynamic raw, String opId) {
    if (raw is bool) return UndoResult(undone: raw, opId: opId);
    if (raw is Map) {
      return UndoResult(
        undone: raw['undone'] == true,
        opId: (raw['opId'] as String?) ?? opId,
        reversedHealthDelta:
            (raw['reversedHealthDelta'] as num?)?.toDouble() ?? 0,
        reversedEnergyDelta:
            (raw['reversedEnergyDelta'] as num?)?.toDouble() ?? 0,
        reversedStaminaDelta:
            (raw['reversedStaminaDelta'] as num?)?.toDouble() ?? 0,
        reversedXpDelta: (raw['reversedXpDelta'] as num?)?.toInt() ?? 0,
      );
    }
    return UndoResult(undone: false, opId: opId);
  }
}

abstract class LocalLogBackend {
  Future<CommitResult> commitBundle({
    required String opId,
    required String localDate,
    required String mealType,
    required String source,
    required List<Map<String, dynamic>> items,
    int waterMl = 0,
    double? healthDelta,
    double? energyDelta,
    int? xpDelta,
  });

  Future<UndoResult> undoOperation(String opId);
  Future<Map<String, dynamic>> getTodaySummary({String? date});
  Future<Map<String, dynamic>> getEntriesForDate(String date);
  Future<void> setTargets({int? targetKcal, int? targetProteinG, int? targetWaterMl});
  Future<void> setPrivacyHidden(bool hidden);
  Future<Map<String, dynamic>> getDiagnostics();
}

class _MethodChannelLogBackend implements LocalLogBackend {
  MethodChannel get _ch => MethodChannel('${AppFlavor.packageId}/db');

  @override
  Future<CommitResult> commitBundle({
    required String opId,
    required String localDate,
    required String mealType,
    required String source,
    required List<Map<String, dynamic>> items,
    int waterMl = 0,
    double? healthDelta,
    double? energyDelta,
    int? xpDelta,
  }) async {
    final res = await _ch.invokeMethod<Map<dynamic, dynamic>>('commitBundle', {
      'opId': opId,
      'localDate': localDate,
      'mealType': mealType,
      'source': source,
      'items': items,
      'waterMl': waterMl,
      if (healthDelta != null) 'healthDelta': healthDelta,
      if (energyDelta != null) 'energyDelta': energyDelta,
      if (xpDelta != null) 'xpDelta': xpDelta,
    });
    return CommitResult.fromMap(res ?? const {});
  }

  @override
  Future<UndoResult> undoOperation(String opId) async {
    final res = await _ch.invokeMethod<dynamic>('undoOperation', {'opId': opId});
    return UndoResult.fromMap(res, opId);
  }

  @override
  Future<Map<String, dynamic>> getTodaySummary({String? date}) async {
    final res = await _ch.invokeMethod<Map<dynamic, dynamic>>(
      'getTodaySummary',
      {if (date != null) 'date': date},
    );
    return Map<String, dynamic>.from(res ?? const {});
  }

  @override
  Future<Map<String, dynamic>> getEntriesForDate(String date) async {
    final res = await _ch.invokeMethod<Map<dynamic, dynamic>>(
      'getEntriesForDate',
      {'date': date},
    );
    return Map<String, dynamic>.from(res ?? const {});
  }

  @override
  Future<void> setTargets({
    int? targetKcal,
    int? targetProteinG,
    int? targetWaterMl,
  }) async {
    await _ch.invokeMethod('setTargets', {
      if (targetKcal != null) 'targetKcal': targetKcal,
      if (targetProteinG != null) 'targetProteinG': targetProteinG,
      if (targetWaterMl != null) 'targetWaterMl': targetWaterMl,
    });
  }

  @override
  Future<void> setPrivacyHidden(bool hidden) async {
    await _ch.invokeMethod('setPrivacyHidden', {'hidden': hidden});
  }

  @override
  Future<Map<String, dynamic>> getDiagnostics() async {
    final res = await _ch.invokeMethod<Map<dynamic, dynamic>>('getDiagnostics');
    return Map<String, dynamic>.from(res ?? const {});
  }
}

/// Deterministic in-memory backend mirroring SQLite WAL atomic bundle & reward ledger.
class InMemoryLocalLogBackend implements LocalLogBackend {
  final Set<String> _appliedOps = {};
  final Set<String> _undoneOps = {};
  final List<Map<String, dynamic>> _meals = [];
  final List<Map<String, dynamic>> _waters = [];
  final Map<String, Map<String, num>> _rewards = {};
  int _rev = 0;
  int _targetKcal = 2000;
  int _targetProteinG = 120;
  int _targetWaterMl = 2500;
  bool _privacyHidden = false;
  DateTime? _lastWaterRewardAt;
  bool failNextWrite = false;

  @override
  Future<CommitResult> commitBundle({
    required String opId,
    required String localDate,
    required String mealType,
    required String source,
    required List<Map<String, dynamic>> items,
    int waterMl = 0,
    double? healthDelta,
    double? energyDelta,
    int? xpDelta,
  }) async {
    if (failNextWrite) {
      failNextWrite = false;
      throw StateError('Simulated database write failure (rolled back)');
    }
    if (_appliedOps.contains(opId)) {
      return CommitResult(
        applied: false,
        alreadyApplied: true,
        opId: opId,
        revision: _rev,
      );
    }

    final kcal =
        items.fold<int>(0, (s, i) => s + ((i['calories'] as num?)?.toInt() ?? 0));
    final prot = items.fold<double>(
        0.0, (s, i) => s + ((i['protein'] as num?)?.toDouble() ?? 0));
    final carbs = items.fold<double>(
        0.0, (s, i) => s + ((i['carbs'] as num?)?.toDouble() ?? 0));
    final fats = items.fold<double>(
        0.0, (s, i) => s + ((i['fats'] as num?)?.toDouble() ?? 0));
    final fiber = items.fold<double>(
        0.0, (s, i) => s + ((i['fiber'] as num?)?.toDouble() ?? 0));
    final safeMl = waterMl.clamp(0, 5000);

    var h = 0.0, e = 0.0, st = 0.0;
    var xp = 0;
    if (items.isNotEmpty) {
      h = healthDelta ?? (mealType == 'lateNight' ? -2.0 : 1.5);
      e = energyDelta ?? (mealType == 'lateNight' ? -2.0 : 2.0);
      if (prot >= 15.0) st += 1.0;
      xp += xpDelta ?? 10;
    }
    if (safeMl > 0) {
      final now = DateTime.now();
      final cooldownOk = _lastWaterRewardAt == null ||
          now.difference(_lastWaterRewardAt!).inMinutes >= 60;
      if (cooldownOk) {
        st += 1.0;
        xp += 2;
        _lastWaterRewardAt = now;
      }
    }

    _appliedOps.add(opId);
    _rev++;
    if (items.isNotEmpty) {
      _meals.add({
        'opId': opId,
        'localDate': localDate,
        'mealType': mealType,
        'source': source,
        'calories': kcal,
        'protein': prot,
        'carbs': carbs,
        'fats': fats,
        'fiber': fiber,
        'items': items,
      });
    }
    if (safeMl > 0) {
      _waters.add({
        'opId': opId,
        'localDate': localDate,
        'volumeMl': safeMl,
        'source': source,
      });
    }
    _rewards[opId] = {'h': h, 'e': e, 's': st, 'xp': xp};

    return CommitResult(
      applied: true,
      alreadyApplied: false,
      opId: opId,
      revision: _rev,
      totalCalories: kcal,
      totalProtein: double.parse(prot.toStringAsFixed(1)),
      volumeMl: safeMl,
      healthDelta: h,
      energyDelta: e,
      staminaDelta: st,
      xpDelta: xp,
    );
  }

  @override
  Future<UndoResult> undoOperation(String opId) async {
    if (!_appliedOps.contains(opId) || _undoneOps.contains(opId)) {
      return UndoResult(undone: false, opId: opId);
    }
    _undoneOps.add(opId);
    _rev++;
    final r = _rewards[opId] ?? const {'h': 0, 'e': 0, 's': 0, 'xp': 0};
    return UndoResult(
      undone: true,
      opId: opId,
      reversedHealthDelta: (r['h'] ?? 0).toDouble(),
      reversedEnergyDelta: (r['e'] ?? 0).toDouble(),
      reversedStaminaDelta: (r['s'] ?? 0).toDouble(),
      reversedXpDelta: (r['xp'] ?? 0).toInt(),
    );
  }

  @override
  Future<Map<String, dynamic>> getTodaySummary({String? date}) async {
    final key = date ?? LocalLogStore.todayKey();
    final activeMeals = _meals
        .where((m) => m['localDate'] == key && !_undoneOps.contains(m['opId']));
    final activeWaters = _waters
        .where((w) => w['localDate'] == key && !_undoneOps.contains(w['opId']));
    return {
      'date': key,
      'revision': _rev,
      'eatenKcal': activeMeals.fold<int>(0, (s, m) => s + (m['calories'] as int)),
      'targetKcal': _targetKcal,
      'proteinG': double.parse(activeMeals
          .fold<double>(0.0, (s, m) => s + (m['protein'] as double))
          .toStringAsFixed(1)),
      'carbsG': double.parse(activeMeals
          .fold<double>(0.0, (s, m) => s + (m['carbs'] as double))
          .toStringAsFixed(1)),
      'fatsG': double.parse(activeMeals
          .fold<double>(0.0, (s, m) => s + (m['fats'] as double))
          .toStringAsFixed(1)),
      'fiberG': double.parse(activeMeals
          .fold<double>(0.0, (s, m) => s + (m['fiber'] as double))
          .toStringAsFixed(1)),
      'targetProteinG': _targetProteinG,
      'waterMl': activeWaters.fold<int>(0, (s, w) => s + (w['volumeMl'] as int)),
      'targetWaterMl': _targetWaterMl,
      'mealCount': activeMeals.length,
      'privacyHidden': _privacyHidden,
    };
  }

  @override
  Future<Map<String, dynamic>> getEntriesForDate(String date) async => {
        'date': date,
        'meals': _meals
            .where((m) => m['localDate'] == date && !_undoneOps.contains(m['opId']))
            .toList(),
        'waters': _waters
            .where((w) => w['localDate'] == date && !_undoneOps.contains(w['opId']))
            .toList(),
      };

  @override
  Future<void> setTargets({
    int? targetKcal,
    int? targetProteinG,
    int? targetWaterMl,
  }) async {
    if (targetKcal != null && targetKcal > 0) _targetKcal = targetKcal;
    if (targetProteinG != null && targetProteinG > 0) _targetProteinG = targetProteinG;
    if (targetWaterMl != null && targetWaterMl > 0) _targetWaterMl = targetWaterMl;
    _rev++;
  }

  @override
  Future<void> setPrivacyHidden(bool hidden) async {
    _privacyHidden = hidden;
    _rev++;
  }

  @override
  Future<Map<String, dynamic>> getDiagnostics() async => {
        'dbVersion': 2,
        'operationsCount': _appliedOps.length,
        'activeMealsCount':
            _meals.where((m) => !_undoneOps.contains(m['opId'])).length,
        'activeWaterEntriesCount':
            _waters.where((w) => !_undoneOps.contains(w['opId'])).length,
      };
}

class LocalLogStore {
  final changes = ValueNotifier<int>(0);
  static final LocalLogStore _instance = LocalLogStore._internal();
  factory LocalLogStore() => _instance;
  LocalLogStore._internal();

  LocalLogBackend _backend = _MethodChannelLogBackend();
  static final Random _rng = Random.secure();

  void useBackendForTesting(LocalLogBackend backend) {
    _backend = backend;
  }

  static String todayKey([DateTime? now]) {
    final d = now ?? DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  static String newOpId(String prefix) {
    final ts = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final rand = _rng.nextInt(1 << 24).toRadixString(36);
    return '${prefix}_${ts}_$rand';
  }

  Future<void> syncNativeFlavor() async {
    try {
      final res = await MethodChannel('${AppFlavor.packageId}/db')
          .invokeMethod<Map<dynamic, dynamic>>('getNativeFlavor');
      final f = res?['flavor'] as String?;
      if (f != null && f.isNotEmpty) {
        AppFlavor.syncNativeFlavor(flavorName: f);
      }
    } catch (_) {}
  }

  Future<CommitResult> commitBundle({
    required String opId,
    required String localDate,
    required String mealType,
    required String source,
    required List<Map<String, dynamic>> items,
    int waterMl = 0,
    double? healthDelta,
    double? energyDelta,
    int? xpDelta,
  }) async {
    final result = await _backend.commitBundle(
        opId: opId,
        localDate: localDate,
        mealType: mealType,
        source: source,
        items: items,
        waterMl: waterMl,
        healthDelta: healthDelta,
        energyDelta: energyDelta,
        xpDelta: xpDelta,
      );
    if (result.applied) changes.value++;
    return result;
  }

  Future<CommitResult> commitMeal({
    required String opId,
    required String localDate,
    required String mealType,
    required String source,
    required List<Map<String, dynamic>> items,
  }) =>
      commitBundle(
        opId: opId,
        localDate: localDate,
        mealType: mealType,
        source: source,
        items: items,
        waterMl: 0,
      );

  Future<CommitResult> commitWater({
    required String opId,
    required String localDate,
    required int volumeMl,
    required String source,
  }) =>
      commitBundle(
        opId: opId,
        localDate: localDate,
        mealType: 'hydration',
        source: source,
        items: const [],
        waterMl: volumeMl,
      );

  Future<UndoResult> undoOperation(String opId) async {
    final result = await _backend.undoOperation(opId);
    changes.value++;
    return result;
  }

  Future<Map<String, dynamic>> getTodaySummary({String? date}) =>
      _backend.getTodaySummary(date: date);

  Future<Map<String, dynamic>> getEntriesForDate(String date) =>
      _backend.getEntriesForDate(date);

  Future<void> setTargets({
    int? targetKcal,
    int? targetProteinG,
    int? targetWaterMl,
  }) =>
      _backend.setTargets(
        targetKcal: targetKcal,
        targetProteinG: targetProteinG,
        targetWaterMl: targetWaterMl,
      );

  Future<void> setPrivacyHidden(bool hidden) =>
      _backend.setPrivacyHidden(hidden);

  Future<Map<String, dynamic>> getDiagnostics() => _backend.getDiagnostics();

  Future<List<Map<String, dynamic>>> searchTieredFoods(String query,
      {int limit = 20}) async {
    try {
      final res = await MethodChannel('${AppFlavor.packageId}/db')
          .invokeMethod<List<dynamic>>(
        'lookupQuickFoods',
        {'query': query, 'limit': limit},
      );
      if (res == null) return const [];
      return res
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, dynamic>> ensureGlobalIndex() async {
    try {
      final res = await MethodChannel('${AppFlavor.packageId}/db')
          .invokeMethod<Map<dynamic, dynamic>>('ensureGlobalIndex');
      return Map<String, dynamic>.from(res ?? const {});
    } catch (e) {
      return {'ok': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getGlobalIndexStatus() async {
    try {
      final res = await MethodChannel('${AppFlavor.packageId}/db')
          .invokeMethod<Map<dynamic, dynamic>>('getGlobalIndexStatus');
      return Map<String, dynamic>.from(res ?? const {});
    } catch (_) {
      return {'ready': false};
    }
  }

  Future<int> migrateLegacyRecords({
    required List<Map<String, dynamic>> meals,
    required List<Map<String, dynamic>> waters,
  }) async {
    try {
      final count = await MethodChannel('${AppFlavor.packageId}/db')
          .invokeMethod<int>(
        'migrateLegacyRecords',
        {'meals': meals, 'waters': waters},
      );
      return count ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// HIWT-only widget customization (guarded natively by BuildConfig.IS_TEST_FLAVOR).
  Future<void> setWidgetStyle({
    required String themeMode,
    required bool animationsEnabled,
  }) async {
    if (!AppFlavor.isTestFlavor) return;
    await MethodChannel('${AppFlavor.packageId}/db').invokeMethod(
      'setWidgetStyle',
      {'themeMode': themeMode, 'animationsEnabled': animationsEnabled},
    );
  }

  Future<void> simulateWidgetDraft(String text) async {
    if (!AppFlavor.isTestFlavor) return;
    await MethodChannel('${AppFlavor.packageId}/db')
        .invokeMethod('simulateWidgetDraft', {'text': text});
  }

  Future<void> refreshWidget({
    String mode = 'today',
    String? message,
    String? unavailableReason,
  }) async {
    try {
      await MethodChannel('${AppFlavor.packageId}/db').invokeMethod(
        'refreshWidget',
        {
          'mode': mode,
          if (message != null) 'message': message,
          if (unavailableReason != null) 'unavailableReason': unavailableReason,
        },
      );
    } catch (_) {}
  }

  Future<void> clearWidgetDraft() async {
    try {
      await MethodChannel('${AppFlavor.packageId}/db')
          .invokeMethod('clearWidgetDraft');
    } catch (_) {}
  }
}
