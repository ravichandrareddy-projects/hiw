// lib/avatar/living/avatar_models.dart
// Data models for the Living Avatar (fifth screen).
//
// Renderer-agnostic on purpose: the lifestyle engine + customization only
// describe *state* (which animation / expression / morph weights to use).
// The Thermion viewer translates that state into Filament calls, and the
// procedural placeholder translates the same state into painter params.
import 'package:flutter/material.dart';

/// The five dynamic lifestyle states shown by the Living Avatar.
/// These are illustrative wellness styles derived from the user's own HIW
/// logs — never a medical diagnosis.
enum LifestyleState {
  highEnergy,
  lowEnergy,
  balanced,
  active,
  recovery;

  String get label => switch (this) {
        LifestyleState.highEnergy => 'High Energy',
        LifestyleState.lowEnergy => 'Low Energy',
        LifestyleState.balanced => 'Balanced',
        LifestyleState.active => 'Active',
        LifestyleState.recovery => 'Recovery',
      };

  IconData get icon => switch (this) {
        LifestyleState.highEnergy => Icons.bolt_rounded,
        LifestyleState.lowEnergy => Icons.battery_alert_rounded,
        LifestyleState.balanced => Icons.self_improvement_rounded,
        LifestyleState.active => Icons.directions_run_rounded,
        LifestyleState.recovery => Icons.nightlight_round,
      };

  /// Candidate glTF animation names, most-preferred first. The viewer picks
  /// the first name actually present in the loaded GLB (case-insensitive,
  /// then substring), so Mixamo/MPFB exports with slightly different names
  /// still map. Celebration is layered on top for goal moments.
  List<String> get animationCandidates => switch (this) {
        LifestyleState.highEnergy => const [
            'High_Energy', 'Idle_Happy', 'HappyIdle', 'Excited', 'Energetic', 'Idle'
          ],
        LifestyleState.lowEnergy => const [
            'Low_Energy', 'Idle_Tired', 'TiredIdle', 'Tired', 'Sad', 'Idle'
          ],
        LifestyleState.balanced => const [
            'Breathing', 'Idle', 'Idle_Breathing'
          ],
        LifestyleState.active => const [
            'Jogging', 'Walking', 'Walk', 'Jog', 'Run', 'Stretching', 'Stretch', 'Idle'
          ],
        LifestyleState.recovery => const [
            'Recovery', 'Resting', 'Rest', 'Idle_Breathing', 'Breathing', 'Sleep', 'Idle'
          ],
      };

  /// Playback speed multiplier for the mapped skeletal animation.
  double get animationSpeed => switch (this) {
        LifestyleState.highEnergy => 1.12,
        LifestyleState.lowEnergy => 0.78,
        LifestyleState.balanced => 1.0,
        LifestyleState.active => 1.05,
        LifestyleState.recovery => 0.7,
      };

  static const celebrationCandidates = ['Celebration', 'Celebrate', 'Happy', 'Wave'];
}

enum AvatarFace {
  auto('Lifestyle'), normal('Normal'), smile('Smile'), serious('Serious'), frustrated('Frustrated');

  const AvatarFace(this.label);
  final String label;

  String v2Clip(LifestyleState state) {
    if (this == AvatarFace.auto && state == LifestyleState.balanced) {
      return 'Face_Attentive';
    }
    return switch (performance(state)) {
      FacialPerformance.normal => 'Face_Neutral',
      FacialPerformance.smile => 'Face_Smile',
      FacialPerformance.serious => 'Face_Serious',
      FacialPerformance.frustrated => 'Face_Frustrated',
      FacialPerformance.happy => 'Face_Happy',
      FacialPerformance.tired => 'Face_Tired',
      FacialPerformance.relaxed => 'Face_Relaxed',
    };
  }

  FacialPerformance performance(LifestyleState state) => switch (this) {
    AvatarFace.normal => FacialPerformance.normal,
    AvatarFace.smile => FacialPerformance.smile,
    AvatarFace.serious => FacialPerformance.serious,
    AvatarFace.frustrated => FacialPerformance.frustrated,
    AvatarFace.auto => switch (state) {
      LifestyleState.highEnergy => FacialPerformance.smile,
      LifestyleState.lowEnergy => FacialPerformance.tired,
      LifestyleState.balanced => FacialPerformance.normal,
      LifestyleState.active => FacialPerformance.happy,
      LifestyleState.recovery => FacialPerformance.relaxed,
    }
  };
}

enum FacialPerformance {
  normal(clip: 'Blink'), smile(clip: 'Smile_Blink'),
  serious(morph: 'Serious'), frustrated(morph: 'Frustrated'),
  tired(morph: 'Tired', strength: .5), happy(morph: 'Happy', strength: .25),
  relaxed(morph: 'Relaxed', strength: .65);

  const FacialPerformance({this.clip, this.morph, this.strength = 1});
  final String? clip;
  final String? morph;
  final double strength;
}

/// Expression/posture parameters driven by a lifestyle state. Used by the
/// placeholder renderer directly, and mapped to morph-target weights
/// (smile/tired/brow/blink) by the Thermion viewer when the GLB has them.
class AvatarExpression {
  /// -1 = downcast … 1 = big smile
  final double smile;
  /// 0 = relaxed … 1 = drooped/tired brows+shoulders
  final double tiredness;
  /// Breaths per second for the idle breathing cycle.
  final double breathRate;
  /// Gentle lateral sway amplitude (fraction of figure height).
  final double sway;
  /// Vertical bounce amplitude for energetic / walking states.
  final double bounce;
  /// Walking leg/arm swing amount (0 = standing idle).
  final double locomotion;

  const AvatarExpression({
    required this.smile,
    required this.tiredness,
    required this.breathRate,
    required this.sway,
    required this.bounce,
    required this.locomotion,
  });

  static const forHighEnergy = AvatarExpression(
      smile: 0.9, tiredness: 0.0, breathRate: 0.34, sway: 0.006, bounce: 0.012, locomotion: 0.0);
  static const forLowEnergy = AvatarExpression(
      smile: -0.35, tiredness: 0.85, breathRate: 0.18, sway: 0.002, bounce: 0.0, locomotion: 0.0);
  static const forBalanced = AvatarExpression(
      smile: 0.25, tiredness: 0.15, breathRate: 0.26, sway: 0.004, bounce: 0.002, locomotion: 0.0);
  static const forActive = AvatarExpression(
      smile: 0.65, tiredness: 0.0, breathRate: 0.5, sway: 0.008, bounce: 0.016, locomotion: 1.0);
  static const forRecovery = AvatarExpression(
      smile: 0.05, tiredness: 0.45, breathRate: 0.2, sway: 0.003, bounce: 0.0, locomotion: 0.0);

  static AvatarExpression of(LifestyleState s) => switch (s) {
        LifestyleState.highEnergy => forHighEnergy,
        LifestyleState.lowEnergy => forLowEnergy,
        LifestyleState.balanced => forBalanced,
        LifestyleState.active => forActive,
        LifestyleState.recovery => forRecovery,
      };
}

enum AvatarGender {
  male,
  female;

  String get label => this == AvatarGender.male ? 'Male' : 'Female';

  /// Bundled fallback asset shipped inside the APK (see
  /// AvatarAssetManager for the on-demand download cache that overrides it).
  String get bundledAsset =>
      this == AvatarGender.male ? 'assets/avatars/male.glb' : 'assets/avatars/female.glb';

  String get fileName => this == AvatarGender.male ? 'male.glb' : 'female.glb';

  // The ten 24 fps samples of the original Blender Blink envelope. Use the
  // same timing for manual expressions, whose morphs share a mesh with the lids.
  double blinkWeightAt(int frame) {
    const samples = [0.0, .395, .79, 1.0, 1.0, .72, .44, .325925926, .114074074, 0.0];
    final peaks = this == AvatarGender.male ? const [26, 102] : const [38, 110];
    for (final peak in peaks) {
      final index = frame % 120 - peak + 3;
      if (index >= 0 && index < samples.length) return samples[index];
    }
    return 0;
  }
}

enum AvatarQuality {
  low,
  medium,
  high;

  String get label => switch (this) {
        AvatarQuality.low => 'Low',
        AvatarQuality.medium => 'Medium',
        AvatarQuality.high => 'High',
      };
}

/// User customization. Persisted as JSON in SharedPreferences by
/// AvatarCustomizationStore. Colour values are ARGB ints.
class AvatarCustomization {
  final AvatarGender gender;
  final AvatarFace face;
  final int skinTone; // index into skinTones
  final int hairStyle; // index into hairStyles
  final Color hairColor;
  final Color eyeColor;
  final Color clothingColor;
  final int outfit;
  final bool lightShoes;
  final int accessory; // index into accessories
  final double heightScale; // 0.9 … 1.08 (placeholder + model scale note)
  final double buildScale; // 0.85 … 1.2 shoulder/width proportion
  final AvatarQuality quality;

  const AvatarCustomization({
    this.gender = AvatarGender.male,
    this.face = AvatarFace.auto,
    this.skinTone = 3,
    this.hairStyle = 0,
    this.hairColor = const Color(0xFF2E1F16),
    this.eyeColor = const Color(0xFF2B1A10),
    this.clothingColor = const Color(0xFF0E9F6E),
    this.outfit = 0,
    this.lightShoes = true,
    this.accessory = 0,
    this.heightScale = 1.0,
    this.buildScale = 1.0,
    this.quality = AvatarQuality.medium,
  });

  static const skinTones = [
    Color(0xFF4A2A1B),
    Color(0xFF6F3B26),
    Color(0xFF9C6644),
    Color(0xFFB07A4F),
    Color(0xFFD3A679),
    Color(0xFFF0CDA8),
  ];
  static const hairColors = [
    Color(0xFF17120E),
    Color(0xFF2E1F16),
    Color(0xFF5A3A22),
    Color(0xFF8A6D3B),
    Color(0xFFD9B36A),
    Color(0xFF7A2E1F),
    Color(0xFF9A938C),
  ];
  static const eyeColors = [
    Color(0xFF2B1A10),
    Color(0xFF5B3A1E),
    Color(0xFF3E5C3A),
    Color(0xFF2E4A6B),
    Color(0xFF6B5320),
  ];
  static const clothingColors = [
    Color(0xFF0E9F6E), // HIW emerald
    Color(0xFF0E7490),
    Color(0xFF24436B),
    Color(0xFF6B2D5B),
    Color(0xFFB4552D),
    Color(0xFF2B2F36),
    Color(0xFF8C6D1F),
  ];
  static const hairStyles = ['Short', 'Long', 'Bun', 'Crop'];
  static const accessories = ['None', 'Cap', 'Glasses', 'Fitness Band', 'Headphones'];

  Color get skinColor => skinTones[skinTone.clamp(0, skinTones.length - 1)];

  AvatarCustomization copyWith({
    AvatarGender? gender,
    AvatarFace? face,
    int? skinTone,
    int? hairStyle,
    Color? hairColor,
    Color? eyeColor,
    Color? clothingColor,
    int? outfit,
    bool? lightShoes,
    int? accessory,
    double? heightScale,
    double? buildScale,
    AvatarQuality? quality,
  }) =>
      AvatarCustomization(
        gender: gender ?? this.gender,
        face: face ?? this.face,
        skinTone: skinTone ?? this.skinTone,
        hairStyle: hairStyle ?? this.hairStyle,
        hairColor: hairColor ?? this.hairColor,
        eyeColor: eyeColor ?? this.eyeColor,
        clothingColor: clothingColor ?? this.clothingColor,
        outfit: outfit ?? this.outfit,
        lightShoes: lightShoes ?? this.lightShoes,
        accessory: accessory ?? this.accessory,
        heightScale: heightScale ?? this.heightScale,
        buildScale: buildScale ?? this.buildScale,
        quality: quality ?? this.quality,
      );

  Map<String, dynamic> toJson() => {
        'gender': gender.name,
        'face': face.name,
        'skinTone': skinTone,
        'hairStyle': hairStyle,
        'hairColor': hairColor.toARGB32(),
        'eyeColor': eyeColor.toARGB32(),
        'clothingColor': clothingColor.toARGB32(),
        'outfit': outfit,
        'lightShoes': lightShoes,
        'accessory': accessory,
        'heightScale': heightScale,
        'buildScale': buildScale,
        'quality': quality.name,
      };

  factory AvatarCustomization.fromJson(Map<String, dynamic> j) =>
      AvatarCustomization(
        gender: j['gender'] == 'female' ? AvatarGender.female : AvatarGender.male,
        face: AvatarFace.values.firstWhere((f) => f.name == j['face'], orElse: () => AvatarFace.auto),
        skinTone: (j['skinTone'] as int?) ?? 3,
        hairStyle: (j['hairStyle'] as int?) ?? 0,
        hairColor: Color((j['hairColor'] as int?) ?? 0xFF2E1F16),
        eyeColor: Color((j['eyeColor'] as int?) ?? 0xFF2B1A10),
        clothingColor: Color((j['clothingColor'] as int?) ?? 0xFF0E9F6E),
        outfit: ((j['outfit'] as int?) ?? 0).clamp(0, 2),
        lightShoes: j['lightShoes'] as bool? ?? true,
        accessory: (j['accessory'] as int?) ?? 0,
        heightScale: ((j['heightScale'] as num?) ?? 1.0).toDouble(),
        buildScale: ((j['buildScale'] as num?) ?? 1.0).toDouble(),
        quality: AvatarQuality.values.firstWhere(
          (q) => q.name == j['quality'],
          orElse: () => AvatarQuality.medium,
        ),
      );
}

/// One of the six compact wellness indicators on the avatar screen.
/// [value01] is null when HIW has no real data for it yet (never fabricated).
class WellnessIndicator {
  final String id; // energy|nutrition|hydration|sleep|activity|recovery
  final String label;
  final IconData icon;
  final double? value01; // 0…1 display scale
  final String valueLabel; // e.g. "72%", "1,840 kcal", "No data"
  final String detail; // honest explanation shown in the detail sheet
  final String source; // where the number came from inside HIW
  final bool hasData;

  const WellnessIndicator({
    required this.id,
    required this.label,
    required this.icon,
    required this.value01,
    required this.valueLabel,
    required this.detail,
    required this.source,
    required this.hasData,
  });
}

/// Everything the lifestyle engine needs. Built by the screen from the real
/// stores (NutritionStore, WaterStore, AvatarStore, AppState, check-in
/// streak, and the user's own quick-log). Nullables = "not logged in HIW".
class LifestyleInput {
  final double? avatarHealth; // 0…100, AvatarStore
  final double? avatarEnergy; // 0…100, AvatarStore
  final double? stamina; // 0…100 daily preview, AvatarStore (water-driven)
  final bool hasAvatarHistory; // any food/water/check-in activity at all
  final int caloriesToday;
  final int calorieTarget; // -1 = no target set
  final double proteinG;
  final int proteinTargetG; // -1 = unknown
  final int waterTicks; // 0…16 glasses logged today
  final double? sleepHours; // user-reported today, null = not logged
  final int? activityMinutes; // user-reported today, null = not logged
  final int? reportedEnergy; // 1…5 user-reported, null = not logged
  final int? reportedRecovery; // 1…5 user-reported, null = not logged
  final int checkInStreak;
  final bool checkedInToday;

  const LifestyleInput({
    required this.avatarHealth,
    required this.avatarEnergy,
    required this.stamina,
    required this.hasAvatarHistory,
    required this.caloriesToday,
    required this.calorieTarget,
    required this.proteinG,
    required this.proteinTargetG,
    required this.waterTicks,
    required this.sleepHours,
    required this.activityMinutes,
    required this.reportedEnergy,
    required this.reportedRecovery,
    required this.checkInStreak,
    required this.checkedInToday,
  });
}

class LifestyleResult {
  final LifestyleState state;
  final List<WellnessIndicator> indicators;
  final String summaryLine;

  const LifestyleResult({
    required this.state,
    required this.indicators,
    required this.summaryLine,
  });

  WellnessIndicator byId(String id) =>
      indicators.firstWhere((i) => i.id == id);
}

/// User-reported quick log for things HIW does not measure automatically
/// (sleep, today's activity, felt energy/recovery). Stored per calendar
/// day; written only from the avatar detail sheets.
class AvatarQuickLog {
  final String date; // yyyy-M-d
  final double? sleepHours;
  final int? activityMinutes;
  final int? reportedEnergy; // 1…5
  final int? reportedRecovery; // 1…5

  const AvatarQuickLog({
    required this.date,
    this.sleepHours,
    this.activityMinutes,
    this.reportedEnergy,
    this.reportedRecovery,
  });

  bool get isEmpty =>
      sleepHours == null &&
      activityMinutes == null &&
      reportedEnergy == null &&
      reportedRecovery == null;

  Map<String, dynamic> toJson() => {
        'date': date,
        'sleepHours': sleepHours,
        'activityMinutes': activityMinutes,
        'reportedEnergy': reportedEnergy,
        'reportedRecovery': reportedRecovery,
      };

  factory AvatarQuickLog.fromJson(Map<String, dynamic> j) => AvatarQuickLog(
        date: j['date'] as String? ?? '',
        sleepHours: (j['sleepHours'] as num?)?.toDouble(),
        activityMinutes: (j['activityMinutes'] as num?)?.toInt(),
        reportedEnergy: (j['reportedEnergy'] as num?)?.toInt(),
        reportedRecovery: (j['reportedRecovery'] as num?)?.toInt(),
      );
}

/// A daily snapshot used by the progress timeline. Saved when the avatar
/// screen is opened with any real HIW data — history only ever contains
/// values that were actually logged that day.
class AvatarDaySnapshot {
  final String date; // yyyy-MM-dd
  final String stateLabel;
  final double? health;
  final double? energy;
  final int calories;
  final int waterTicks;
  final double? sleepHours;
  final int? activityMinutes;

  const AvatarDaySnapshot({
    required this.date,
    required this.stateLabel,
    required this.health,
    required this.energy,
    required this.calories,
    required this.waterTicks,
    required this.sleepHours,
    required this.activityMinutes,
  });

  Map<String, dynamic> toJson() => {
        'date': date,
        'stateLabel': stateLabel,
        'health': health,
        'energy': energy,
        'calories': calories,
        'waterTicks': waterTicks,
        'sleepHours': sleepHours,
        'activityMinutes': activityMinutes,
      };

  factory AvatarDaySnapshot.fromJson(Map<String, dynamic> j) =>
      AvatarDaySnapshot(
        date: j['date'] as String? ?? '',
        stateLabel: j['stateLabel'] as String? ?? 'Balanced',
        health: (j['health'] as num?)?.toDouble(),
        energy: (j['energy'] as num?)?.toDouble(),
        calories: (j['calories'] as num?)?.toInt() ?? 0,
        waterTicks: (j['waterTicks'] as num?)?.toInt() ?? 0,
        sleepHours: (j['sleepHours'] as num?)?.toDouble(),
        activityMinutes: (j['activityMinutes'] as num?)?.toInt(),
      );
}
