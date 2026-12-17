// lib/avatar/living/avatar_progress_service.dart
// Daily snapshots behind the avatar progress timeline (daily / weekly /
// monthly). A snapshot is written when the avatar screen is opened with
// real HIW data — the timeline therefore only ever shows values that were
// actually logged that day, growing more complete over time.
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'avatar_models.dart';

class AvatarProgressService {
  static const _key = 'livingAvatarSnapshotsV1';
  static const _maxEntries = 400; // ~13 months of daily snapshots

  static String dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<List<AvatarDaySnapshot>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return const [];
      final list = jsonDecode(raw) as List<dynamic>;
      final snaps = list
          .map((e) => AvatarDaySnapshot.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
      return snaps;
    } catch (_) {
      return const [];
    }
  }

  /// Insert-or-replace today's snapshot. Returns the full updated list.
  Future<List<AvatarDaySnapshot>> upsertToday(AvatarDaySnapshot snap) async {
    final all = await load();
    final idx = all.indexWhere((s) => s.date == snap.date);
    if (idx >= 0) {
      all[idx] = snap;
    } else {
      all.add(snap);
    }
    if (all.length > _maxEntries) {
      all.removeRange(0, all.length - _maxEntries);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _key, jsonEncode(all.map((s) => s.toJson()).toList()));
    } catch (_) {}
    return all;
  }

  /// Snapshots inside [days] ending today (inclusive).
  static List<AvatarDaySnapshot> window(List<AvatarDaySnapshot> all, int days) {
    final now = DateTime.now();
    final from = now.subtract(Duration(days: days - 1));
    final fromKey = dateKey(from);
    return all.where((s) => s.date.compareTo(fromKey) >= 0).toList();
  }

  static double? average(Iterable<double?> values) {
    final vals = values.whereType<double>().toList();
    if (vals.isEmpty) return null;
    return vals.reduce((a, b) => a + b) / vals.length;
  }
}
