// lib/core/voice/voice_draft_controller.dart
// Volatile in-memory draft state with TTL expiry, "Add more" append,
// inline corrections, and zero persistence until explicit Confirm.
import 'package:flutter/foundation.dart';
import '../food_item.dart';
import 'meal_draft_parser.dart';
import 'voice_models.dart';

class VoiceDraftController extends ChangeNotifier {
  static const Duration draftTtl = Duration(minutes: 30);

  ParsedMealDraft? _draft;
  int lastParseLatencyMs = 0;

  ParsedMealDraft? get draft {
    final d = _draft;
    if (d != null && DateTime.now().difference(d.createdAt) > draftTtl) {
      _draft = null;
      return null;
    }
    return d;
  }

  void ingestTranscript(String transcript, {DateTime? now}) {
    final sw = Stopwatch()..start();
    _draft = MealDraftParser.parse(
      transcript,
      existing: draft,
      now: now,
    );
    sw.stop();
    lastParseLatencyMs = sw.elapsedMilliseconds;
    notifyListeners();
  }

  void setMealType(MealType mealType) {
    final d = draft;
    if (d == null) return;
    _draft = d.copyWith(mealType: mealType);
    notifyListeners();
  }

  void updateFoodWeight(String lineId, int newWeightG) {
    final d = draft;
    if (d == null) return;
    final updated = d.foods
        .map((f) => f.id == lineId ? f.scaledToWeight(newWeightG) : f)
        .toList();
    _draft = d.copyWith(foods: updated);
    notifyListeners();
  }

  void removeFood(String lineId) {
    final d = draft;
    if (d == null) return;
    _draft = d.copyWith(foods: d.foods.where((f) => f.id != lineId).toList());
    notifyListeners();
  }

  void updateWaterMl(String lineId, int ml) {
    final d = draft;
    if (d == null) return;
    final updated = d.waters
        .map((w) => w.id == lineId
            ? w.copyWith(volumeMl: ml.clamp(50, 5000), needsContainerSize: false)
            : w)
        .toList();
    _draft = d.copyWith(waters: updated);
    notifyListeners();
  }

  void removeWater(String lineId) {
    final d = draft;
    if (d == null) return;
    _draft = d.copyWith(waters: d.waters.where((w) => w.id != lineId).toList());
    notifyListeners();
  }

  void clear() {
    _draft = null;
    lastParseLatencyMs = 0;
    notifyListeners();
  }
}
