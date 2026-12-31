// lib/core/voice/voice_models.dart
// Shared models for offline English STT capability and editable multi-item drafts.
import '../food_item.dart';

class VoiceCapability {
  final int apiLevel;
  final bool hasMicPermission;
  final bool hasRecognizerService;
  final bool onDeviceAvailable;
  final List<String> installedEnglishLocales;
  final List<String> downloadableEnglishLocales;
  final String activeLocale;
  final bool offlineVerified;
  final bool canListenOffline;
  final String? unavailableReason;
  final String userMessage;

  const VoiceCapability({
    required this.apiLevel,
    required this.hasMicPermission,
    required this.hasRecognizerService,
    required this.onDeviceAvailable,
    required this.installedEnglishLocales,
    required this.downloadableEnglishLocales,
    required this.activeLocale,
    required this.offlineVerified,
    required this.canListenOffline,
    required this.unavailableReason,
    required this.userMessage,
  });

  factory VoiceCapability.fromMap(Map<dynamic, dynamic> m) => VoiceCapability(
        apiLevel: (m['apiLevel'] as num?)?.toInt() ?? 0,
        hasMicPermission: m['hasMicPermission'] == true,
        hasRecognizerService: m['hasRecognizerService'] == true,
        onDeviceAvailable: m['onDeviceAvailable'] == true,
        installedEnglishLocales:
            (m['installedEnglishLocales'] as List?)?.cast<String>() ?? const [],
        downloadableEnglishLocales:
            (m['downloadableEnglishLocales'] as List?)?.cast<String>() ??
                const [],
        activeLocale: (m['activeLocale'] as String?) ?? 'en-IN',
        offlineVerified: m['offlineVerified'] == true,
        canListenOffline: m['canListenOffline'] == true,
        unavailableReason: m['unavailableReason'] as String?,
        userMessage: (m['userMessage'] as String?) ??
            'Offline English voice unavailable. Use typing instead.',
      );

  factory VoiceCapability.unavailable(String reason, String message) =>
      VoiceCapability(
        apiLevel: 0,
        hasMicPermission: false,
        hasRecognizerService: false,
        onDeviceAvailable: false,
        installedEnglishLocales: const [],
        downloadableEnglishLocales: const [],
        activeLocale: 'en-IN',
        offlineVerified: false,
        canListenOffline: false,
        unavailableReason: reason,
        userMessage: message,
      );
}

class DraftFoodLine {
  final String id;
  final String name;
  final String rawPhrase;
  final double qty;
  final String unit;
  final int weightG;
  final int calories;
  final double protein;
  final double carbs;
  final double fats;
  final double fiber;
  final bool needsQuantity;
  final bool unmatched;
  final List<String> preparationHints;
  final double confidence;

  const DraftFoodLine({
    required this.id,
    required this.name,
    required this.rawPhrase,
    required this.qty,
    required this.unit,
    required this.weightG,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fats,
    required this.fiber,
    this.needsQuantity = false,
    this.unmatched = false,
    this.preparationHints = const [],
    this.confidence = 0.85,
  });

  DraftFoodLine copyWith({
    String? name,
    double? qty,
    String? unit,
    int? weightG,
    int? calories,
    double? protein,
    double? carbs,
    double? fats,
    double? fiber,
    bool? needsQuantity,
    bool? unmatched,
  }) {
    return DraftFoodLine(
      id: id,
      name: name ?? this.name,
      rawPhrase: rawPhrase,
      qty: qty ?? this.qty,
      unit: unit ?? this.unit,
      weightG: weightG ?? this.weightG,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fats: fats ?? this.fats,
      fiber: fiber ?? this.fiber,
      needsQuantity: needsQuantity ?? this.needsQuantity,
      unmatched: unmatched ?? this.unmatched,
      preparationHints: preparationHints,
      confidence: confidence,
    );
  }

  /// Scale nutrients linearly when the user edits grams or count.
  DraftFoodLine scaledToWeight(int newWeightG) {
    final safeNew = newWeightG.clamp(1, 5000);
    if (weightG <= 0) {
      return copyWith(weightG: safeNew, qty: safeNew.toDouble(), unit: 'g', needsQuantity: false);
    }
    final ratio = safeNew / weightG;
    double r1(double v) => double.parse((v * ratio).toStringAsFixed(1));
    return copyWith(
      weightG: safeNew,
      qty: unit == 'g' ? safeNew.toDouble() : double.parse((qty * ratio).toStringAsFixed(2)),
      calories: (calories * ratio).round(),
      protein: r1(protein),
      carbs: r1(carbs),
      fats: r1(fats),
      fiber: r1(fiber),
      needsQuantity: false,
    );
  }

  Map<String, dynamic> toDbItem() => {
        'name': name,
        'foodId': id,
        'qty': qty,
        'unit': unit,
        'weightG': weightG,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fats': fats,
        'fiber': fiber,
      };
}

class DraftWaterLine {
  final String id;
  final int volumeMl;
  final bool needsContainerSize;

  const DraftWaterLine({
    required this.id,
    required this.volumeMl,
    this.needsContainerSize = false,
  });

  DraftWaterLine copyWith({int? volumeMl, bool? needsContainerSize}) =>
      DraftWaterLine(
        id: id,
        volumeMl: volumeMl ?? this.volumeMl,
        needsContainerSize: needsContainerSize ?? this.needsContainerSize,
      );
}

class ParsedMealDraft {
  final String opId;
  final String rawTranscript;
  final DateTime localDate;
  final String dateLabel;
  final MealType mealType;
  final List<DraftFoodLine> foods;
  final List<DraftWaterLine> waters;
  final DateTime createdAt;

  const ParsedMealDraft({
    this.opId = '',
    required this.rawTranscript,
    required this.localDate,
    required this.dateLabel,
    required this.mealType,
    required this.foods,
    required this.waters,
    required this.createdAt,
  });

  String get localDateKey =>
      '${localDate.year.toString().padLeft(4, '0')}-'
      '${localDate.month.toString().padLeft(2, '0')}-'
      '${localDate.day.toString().padLeft(2, '0')}';

  int get totalCalories => foods.fold(0, (s, f) => s + f.calories);
  double get totalProtein =>
      double.parse(foods.fold(0.0, (s, f) => s + f.protein).toStringAsFixed(1));
  double get totalCarbs =>
      double.parse(foods.fold(0.0, (s, f) => s + f.carbs).toStringAsFixed(1));
  double get totalFats =>
      double.parse(foods.fold(0.0, (s, f) => s + f.fats).toStringAsFixed(1));
  double get totalFiber =>
      double.parse(foods.fold(0.0, (s, f) => s + f.fiber).toStringAsFixed(1));
  int get totalWaterMl => waters.fold(0, (s, w) => s + w.volumeMl);

  bool get isEmpty => foods.isEmpty && waters.isEmpty;
  bool get hasUnmatched => foods.any((f) => f.unmatched);
  bool get hasAmbiguities =>
      foods.any((f) => f.needsQuantity || f.unmatched) ||
      waters.any((w) => w.needsContainerSize);

  ParsedMealDraft copyWith({
    String? opId,
    String? rawTranscript,
    DateTime? localDate,
    String? dateLabel,
    MealType? mealType,
    List<DraftFoodLine>? foods,
    List<DraftWaterLine>? waters,
  }) =>
      ParsedMealDraft(
        opId: opId ?? this.opId,
        rawTranscript: rawTranscript ?? this.rawTranscript,
        localDate: localDate ?? this.localDate,
        dateLabel: dateLabel ?? this.dateLabel,
        mealType: mealType ?? this.mealType,
        foods: foods ?? this.foods,
        waters: waters ?? this.waters,
        createdAt: createdAt,
      );
}
