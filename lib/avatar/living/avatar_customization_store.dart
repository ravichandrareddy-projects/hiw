// lib/avatar/living/avatar_customization_store.dart
// Persistence for Living Avatar customization + the user's own quick-log
// (sleep / activity / felt energy & recovery). SharedPreferences only —
// the same lightweight store HIW already uses everywhere. No new packages.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'avatar_models.dart';

class AvatarCustomizationStore extends ChangeNotifier {
  static final AvatarCustomizationStore _instance =
      AvatarCustomizationStore._internal();
  factory AvatarCustomizationStore() => _instance;
  AvatarCustomizationStore._internal();

  static const _key = 'livingAvatarCustomizationV1';

  AvatarCustomization _value = const AvatarCustomization();
  AvatarCustomization get value => _value;
  bool _loaded = false;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null) {
        _value = AvatarCustomization.fromJson(
            jsonDecode(raw) as Map<String, dynamic>);
        notifyListeners();
      }
    } catch (_) {
      // Corrupt prefs must never break the avatar screen — keep defaults.
    }
  }

  Future<void> update(AvatarCustomization next) async {
    _value = next;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(next.toJson()));
    } catch (_) {}
  }
}

/// Per-day user-reported values. HIW has no sleep/step sensors wired up, so
/// these are only ever what the user typed in the avatar quick-log.
class AvatarQuickLogStore extends ChangeNotifier {
  static final AvatarQuickLogStore _instance = AvatarQuickLogStore._internal();
  factory AvatarQuickLogStore() => _instance;
  AvatarQuickLogStore._internal();

  static const _key = 'livingAvatarQuickLogV1';

  AvatarQuickLog _today = AvatarQuickLog(date: _todayKey());
  AvatarQuickLog get today => _today;
  bool _loaded = false;

  static String _todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null) {
        final parsed =
            AvatarQuickLog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        if (parsed.date == _todayKey()) {
          _today = parsed;
          notifyListeners();
          return;
        }
      }
      _today = AvatarQuickLog(date: _todayKey());
    } catch (_) {}
  }

  Future<void> save({
    double? sleepHours,
    int? activityMinutes,
    int? reportedEnergy,
    int? reportedRecovery,
  }) async {
    _today = AvatarQuickLog(
      date: _todayKey(),
      sleepHours: sleepHours ?? _today.sleepHours,
      activityMinutes: activityMinutes ?? _today.activityMinutes,
      reportedEnergy: reportedEnergy ?? _today.reportedEnergy,
      reportedRecovery: reportedRecovery ?? _today.reportedRecovery,
    );
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(_today.toJson()));
    } catch (_) {}
  }
}
