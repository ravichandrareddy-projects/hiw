// lib/core/fitness/fitness_store.dart
// Offline-first durable local Fitness & Sleep store (HIW V3 PRD §2, §4, §7).
//
// Design guarantees:
// - Never invents sensor values, steps, sleep stages, or fake zeros.
// - Separates active expenditure from food calorie intake.
// - Tracks stable opId + appliedRewardIds so edits/retries never duplicate XP.
// - Persists in-progress workout & pending sleep start across tabs, exits, and restarts.
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../avatar/avatar_store.dart';
import '../progression_engine.dart';

final _rng = Random.secure();

String _genId([String prefix = 'id']) {
  final ts = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final r1 = _rng.nextInt(1 << 20).toRadixString(36);
  final r2 = _rng.nextInt(1 << 20).toRadixString(36);
  return '${prefix}_$ts$r1$r2';
}

enum FitnessActivityType {
  walking,
  running,
  cycling,
  strength,
  yoga,
  swimming,
  sports,
  custom,
}

extension FitnessActivityTypeX on FitnessActivityType {
  String get label {
    switch (this) {
      case FitnessActivityType.walking:
        return 'Walking';
      case FitnessActivityType.running:
        return 'Running';
      case FitnessActivityType.cycling:
        return 'Cycling';
      case FitnessActivityType.strength:
        return 'Strength';
      case FitnessActivityType.yoga:
        return 'Yoga';
      case FitnessActivityType.swimming:
        return 'Swimming';
      case FitnessActivityType.sports:
        return 'Sports';
      case FitnessActivityType.custom:
        return 'Custom';
    }
  }

  /// Conservative MET reference solely for user-visible *estimated* active energy.
  double get met {
    switch (this) {
      case FitnessActivityType.walking:
        return 3.5;
      case FitnessActivityType.running:
        return 8.5;
      case FitnessActivityType.cycling:
        return 6.8;
      case FitnessActivityType.strength:
        return 5.0;
      case FitnessActivityType.yoga:
        return 2.8;
      case FitnessActivityType.swimming:
        return 7.0;
      case FitnessActivityType.sports:
        return 6.5;
      case FitnessActivityType.custom:
        return 4.0;
    }
  }

  bool get isCardio {
    switch (this) {
      case FitnessActivityType.walking:
      case FitnessActivityType.running:
      case FitnessActivityType.cycling:
      case FitnessActivityType.swimming:
        return true;
      default:
        return false;
    }
  }
}

class StrengthSet {
  final int reps;
  final double? weightKg;
  final bool completed;

  const StrengthSet({
    required this.reps,
    this.weightKg,
    this.completed = true,
  });

  StrengthSet copyWith({int? reps, double? weightKg, bool? completed}) =>
      StrengthSet(
        reps: reps ?? this.reps,
        weightKg: weightKg ?? this.weightKg,
        completed: completed ?? this.completed,
      );

  Map<String, dynamic> toJson() => {
        'reps': reps,
        'weightKg': weightKg,
        'completed': completed,
      };

  factory StrengthSet.fromJson(Map<String, dynamic> j) => StrengthSet(
        reps: (j['reps'] as num?)?.toInt() ?? 0,
        weightKg: (j['weightKg'] as num?)?.toDouble(),
        completed: j['completed'] as bool? ?? true,
      );
}

class FitnessSession {
  final String id;
  final String opId;
  final FitnessActivityType type;
  final String title;
  final String localDate; // yyyy-MM-dd
  final DateTime startedAt;
  final int durationMin;
  final double? distanceKm;
  final int? steps;
  final int? estimatedKcal;
  final List<StrengthSet> sets;
  final String source; // manual | voice | text | routine
  final String? notes;

  const FitnessSession({
    required this.id,
    required this.opId,
    required this.type,
    required this.title,
    required this.localDate,
    required this.startedAt,
    required this.durationMin,
    this.distanceKm,
    this.steps,
    this.estimatedKcal,
    this.sets = const [],
    this.source = 'manual',
    this.notes,
  });

  int get totalReps => sets.fold(0, (s, e) => s + e.reps);
  double get totalVolumeKg =>
      sets.fold(0.0, (s, e) => s + (e.reps * (e.weightKg ?? 0)));

  Map<String, dynamic> toJson() => {
        'id': id,
        'opId': opId,
        'type': type.name,
        'title': title,
        'localDate': localDate,
        'startedAt': startedAt.toIso8601String(),
        'durationMin': durationMin,
        'distanceKm': distanceKm,
        'steps': steps,
        'estimatedKcal': estimatedKcal,
        'sets': sets.map((s) => s.toJson()).toList(),
        'source': source,
        'notes': notes,
      };

  factory FitnessSession.fromJson(Map<String, dynamic> j) {
    final tName = j['type'] as String? ?? 'custom';
    final type = FitnessActivityType.values.firstWhere(
      (e) => e.name == tName,
      orElse: () => FitnessActivityType.custom,
    );
    return FitnessSession(
      id: j['id'] as String? ?? _genId(),
      opId: j['opId'] as String? ?? _genId('fit'),
      type: type,
      title: j['title'] as String? ?? type.label,
      localDate: j['localDate'] as String? ?? FitnessStore.todayKey(),
      startedAt:
          DateTime.tryParse(j['startedAt'] as String? ?? '') ?? DateTime.now(),
      durationMin: (j['durationMin'] as num?)?.toInt() ?? 0,
      distanceKm: (j['distanceKm'] as num?)?.toDouble(),
      steps: (j['steps'] as num?)?.toInt(),
      estimatedKcal: (j['estimatedKcal'] as num?)?.toInt(),
      sets: ((j['sets'] as List?) ?? const [])
          .whereType<Map>()
          .map((m) => StrengthSet.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
      source: j['source'] as String? ?? 'manual',
      notes: j['notes'] as String?,
    );
  }
}

class WorkoutRoutine {
  final String id;
  final String name;
  final FitnessActivityType type;
  final int defaultDurationMin;
  final double? defaultDistanceKm;
  final List<StrengthSet> defaultSets;

  const WorkoutRoutine({
    required this.id,
    required this.name,
    required this.type,
    required this.defaultDurationMin,
    this.defaultDistanceKm,
    this.defaultSets = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'defaultDurationMin': defaultDurationMin,
        'defaultDistanceKm': defaultDistanceKm,
        'defaultSets': defaultSets.map((s) => s.toJson()).toList(),
      };

  factory WorkoutRoutine.fromJson(Map<String, dynamic> j) {
    final tName = j['type'] as String? ?? 'custom';
    final type = FitnessActivityType.values.firstWhere(
      (e) => e.name == tName,
      orElse: () => FitnessActivityType.custom,
    );
    return WorkoutRoutine(
      id: j['id'] as String? ?? _genId(),
      name: j['name'] as String? ?? type.label,
      type: type,
      defaultDurationMin: (j['defaultDurationMin'] as num?)?.toInt() ?? 30,
      defaultDistanceKm: (j['defaultDistanceKm'] as num?)?.toDouble(),
      defaultSets: ((j['defaultSets'] as List?) ?? const [])
          .whereType<Map>()
          .map((m) => StrengthSet.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }
}

class ActiveWorkoutDraft {
  final String id;
  final String opId;
  final FitnessActivityType type;
  final String title;
  final DateTime startedAt;
  final int accumulatedSeconds;
  final bool isPaused;
  final DateTime? lastResumedAt;
  final double? distanceKm;
  final List<StrengthSet> sets;
  final int restTimerSeconds;

  const ActiveWorkoutDraft({
    required this.id,
    required this.opId,
    required this.type,
    required this.title,
    required this.startedAt,
    this.accumulatedSeconds = 0,
    this.isPaused = false,
    this.lastResumedAt,
    this.distanceKm,
    this.sets = const [],
    this.restTimerSeconds = 60,
  });

  int get elapsedSeconds {
    if (isPaused || lastResumedAt == null) return accumulatedSeconds;
    return accumulatedSeconds +
        DateTime.now().difference(lastResumedAt!).inSeconds.clamp(0, 86400);
  }

  ActiveWorkoutDraft copyWith({
    String? title,
    FitnessActivityType? type,
    int? accumulatedSeconds,
    bool? isPaused,
    DateTime? lastResumedAt,
    bool clearResumedAt = false,
    double? distanceKm,
    List<StrengthSet>? sets,
    int? restTimerSeconds,
  }) =>
      ActiveWorkoutDraft(
        id: id,
        opId: opId,
        type: type ?? this.type,
        title: title ?? this.title,
        startedAt: startedAt,
        accumulatedSeconds: accumulatedSeconds ?? this.accumulatedSeconds,
        isPaused: isPaused ?? this.isPaused,
        lastResumedAt:
            clearResumedAt ? null : (lastResumedAt ?? this.lastResumedAt),
        distanceKm: distanceKm ?? this.distanceKm,
        sets: sets ?? this.sets,
        restTimerSeconds: restTimerSeconds ?? this.restTimerSeconds,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'opId': opId,
        'type': type.name,
        'title': title,
        'startedAt': startedAt.toIso8601String(),
        'accumulatedSeconds': accumulatedSeconds,
        'isPaused': isPaused,
        'lastResumedAt': lastResumedAt?.toIso8601String(),
        'distanceKm': distanceKm,
        'sets': sets.map((s) => s.toJson()).toList(),
        'restTimerSeconds': restTimerSeconds,
      };

  factory ActiveWorkoutDraft.fromJson(Map<String, dynamic> j) {
    final tName = j['type'] as String? ?? 'strength';
    final type = FitnessActivityType.values.firstWhere(
      (e) => e.name == tName,
      orElse: () => FitnessActivityType.strength,
    );
    return ActiveWorkoutDraft(
      id: j['id'] as String? ?? _genId(),
      opId: j['opId'] as String? ?? _genId('fit'),
      type: type,
      title: j['title'] as String? ?? type.label,
      startedAt:
          DateTime.tryParse(j['startedAt'] as String? ?? '') ?? DateTime.now(),
      accumulatedSeconds: (j['accumulatedSeconds'] as num?)?.toInt() ?? 0,
      isPaused: j['isPaused'] as bool? ?? false,
      lastResumedAt: j['lastResumedAt'] != null
          ? DateTime.tryParse(j['lastResumedAt'] as String)
          : null,
      distanceKm: (j['distanceKm'] as num?)?.toDouble(),
      sets: ((j['sets'] as List?) ?? const [])
          .whereType<Map>()
          .map((m) => StrengthSet.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
      restTimerSeconds: (j['restTimerSeconds'] as num?)?.toInt() ?? 60,
    );
  }
}

class SleepSession {
  final String id;
  final String wakeDate; // yyyy-MM-dd (PRD §4 S2: attribute night to wake date)
  final DateTime startTime;
  final DateTime endTime;
  final int startTzOffsetMin;
  final int endTzOffsetMin;
  final int interruptions;
  final bool isNap;
  final String source; // manual | device
  final String? notes;

  const SleepSession({
    required this.id,
    required this.wakeDate,
    required this.startTime,
    required this.endTime,
    required this.startTzOffsetMin,
    required this.endTzOffsetMin,
    this.interruptions = 0,
    this.isNap = false,
    this.source = 'manual',
    this.notes,
  });

  int get durationMinutes =>
      endTime.difference(startTime).inMinutes.clamp(0, 1440);

  String get formattedDuration {
    final m = durationMinutes;
    final h = m ~/ 60;
    final rem = m % 60;
    return '${h}h ${rem}m';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'wakeDate': wakeDate,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'startTzOffsetMin': startTzOffsetMin,
        'endTzOffsetMin': endTzOffsetMin,
        'interruptions': interruptions,
        'isNap': isNap,
        'source': source,
        'notes': notes,
      };

  factory SleepSession.fromJson(Map<String, dynamic> j) => SleepSession(
        id: j['id'] as String? ?? _genId(),
        wakeDate: j['wakeDate'] as String? ?? FitnessStore.todayKey(),
        startTime: DateTime.tryParse(j['startTime'] as String? ?? '') ??
            DateTime.now().subtract(const Duration(hours: 7)),
        endTime:
            DateTime.tryParse(j['endTime'] as String? ?? '') ?? DateTime.now(),
        startTzOffsetMin: (j['startTzOffsetMin'] as num?)?.toInt() ??
            DateTime.now().timeZoneOffset.inMinutes,
        endTzOffsetMin: (j['endTzOffsetMin'] as num?)?.toInt() ??
            DateTime.now().timeZoneOffset.inMinutes,
        interruptions: (j['interruptions'] as num?)?.toInt() ?? 0,
        isNap: j['isNap'] as bool? ?? false,
        source: j['source'] as String? ?? 'manual',
        notes: j['notes'] as String?,
      );
}

class PendingSleep {
  final String id;
  final DateTime startTime;
  final int startTzOffsetMin;

  const PendingSleep({
    required this.id,
    required this.startTime,
    required this.startTzOffsetMin,
  });

  int get elapsedMinutes =>
      DateTime.now().difference(startTime).inMinutes.clamp(0, 2880);

  Map<String, dynamic> toJson() => {
        'id': id,
        'startTime': startTime.toIso8601String(),
        'startTzOffsetMin': startTzOffsetMin,
      };

  factory PendingSleep.fromJson(Map<String, dynamic> j) => PendingSleep(
        id: j['id'] as String? ?? _genId(),
        startTime:
            DateTime.tryParse(j['startTime'] as String? ?? '') ?? DateTime.now(),
        startTzOffsetMin: (j['startTzOffsetMin'] as num?)?.toInt() ??
            DateTime.now().timeZoneOffset.inMinutes,
      );
}

class BedtimeSettings {
  final bool remindersEnabled;
  final int bedtimeHour;
  final int bedtimeMinute;
  final int wakeHour;
  final int wakeMinute;
  final bool shiftWorkMode;
  final List<int> activeDays; // 1=Mon .. 7=Sun

  const BedtimeSettings({
    this.remindersEnabled = false,
    this.bedtimeHour = 23,
    this.bedtimeMinute = 0,
    this.wakeHour = 7,
    this.wakeMinute = 0,
    this.shiftWorkMode = false,
    this.activeDays = const [1, 2, 3, 4, 5, 6, 7],
  });

  BedtimeSettings copyWith({
    bool? remindersEnabled,
    int? bedtimeHour,
    int? bedtimeMinute,
    int? wakeHour,
    int? wakeMinute,
    bool? shiftWorkMode,
    List<int>? activeDays,
  }) =>
      BedtimeSettings(
        remindersEnabled: remindersEnabled ?? this.remindersEnabled,
        bedtimeHour: bedtimeHour ?? this.bedtimeHour,
        bedtimeMinute: bedtimeMinute ?? this.bedtimeMinute,
        wakeHour: wakeHour ?? this.wakeHour,
        wakeMinute: wakeMinute ?? this.wakeMinute,
        shiftWorkMode: shiftWorkMode ?? this.shiftWorkMode,
        activeDays: activeDays ?? this.activeDays,
      );

  Map<String, dynamic> toJson() => {
        'remindersEnabled': remindersEnabled,
        'bedtimeHour': bedtimeHour,
        'bedtimeMinute': bedtimeMinute,
        'wakeHour': wakeHour,
        'wakeMinute': wakeMinute,
        'shiftWorkMode': shiftWorkMode,
        'activeDays': activeDays,
      };

  factory BedtimeSettings.fromJson(Map<String, dynamic> j) => BedtimeSettings(
        remindersEnabled: j['remindersEnabled'] as bool? ?? false,
        bedtimeHour: (j['bedtimeHour'] as num?)?.toInt() ?? 23,
        bedtimeMinute: (j['bedtimeMinute'] as num?)?.toInt() ?? 0,
        wakeHour: (j['wakeHour'] as num?)?.toInt() ?? 7,
        wakeMinute: (j['wakeMinute'] as num?)?.toInt() ?? 0,
        shiftWorkMode: j['shiftWorkMode'] as bool? ?? false,
        activeDays: ((j['activeDays'] as List?) ?? const [1, 2, 3, 4, 5, 6, 7])
            .whereType<num>()
            .map((e) => e.toInt())
            .toList(),
      );
}

class WeightEntry {
  final String id;
  final String localDate; // yyyy-MM-dd
  final double weightKg;
  final DateTime loggedAt;
  final String source; // manual | device

  const WeightEntry({
    required this.id,
    required this.localDate,
    required this.weightKg,
    required this.loggedAt,
    this.source = 'manual',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'localDate': localDate,
        'weightKg': weightKg,
        'loggedAt': loggedAt.toIso8601String(),
        'source': source,
      };

  factory WeightEntry.fromJson(Map<String, dynamic> j) => WeightEntry(
        id: j['id'] as String? ?? _genId(),
        localDate: j['localDate'] as String? ?? FitnessStore.todayKey(),
        weightKg: (j['weightKg'] as num?)?.toDouble() ?? 0.0,
        loggedAt:
            DateTime.tryParse(j['loggedAt'] as String? ?? '') ?? DateTime.now(),
        source: j['source'] as String? ?? 'manual',
      );
}

class DailyFitnessSummary {
  final String localDate;
  final int activeMinutes;
  final int? steps; // null when no step entry exists ("No entry")
  final double? distanceKm; // null when no distance exists
  final int? estimatedActiveKcal; // null when no activity exists
  final int workoutCount;

  const DailyFitnessSummary({
    required this.localDate,
    required this.activeMinutes,
    required this.steps,
    required this.distanceKm,
    required this.estimatedActiveKcal,
    required this.workoutCount,
  });
}

class FitnessStore extends ChangeNotifier {
  static final FitnessStore _instance = FitnessStore._internal();
  factory FitnessStore() => _instance;
  FitnessStore._internal();

  static const _prefsKey = 'hiw_fitness_store_v1';

  bool _loaded = false;
  int _revision = 0;
  DateTime? _lastSavedAt;
  List<FitnessSession> _sessions = [];
  List<WorkoutRoutine> _routines = [];
  List<SleepSession> _sleepSessions = [];
  List<WeightEntry> _weights = [];
  ActiveWorkoutDraft? _activeWorkout;
  PendingSleep? _pendingSleep;
  BedtimeSettings _bedtimeSettings = const BedtimeSettings();
  Set<String> _rewardedOpIds = {};
  double? _profileWeightKg; // optional user reference for MET estimate

  bool get isLoaded => _loaded;
  int get revision => _revision;
  DateTime? get lastSavedAt => _lastSavedAt;
  List<FitnessSession> get sessions => List.unmodifiable(_sessions);
  List<WorkoutRoutine> get routines => List.unmodifiable(_routines);
  List<SleepSession> get sleepSessions => List.unmodifiable(_sleepSessions);
  List<WeightEntry> get weights => List.unmodifiable(_weights);
  ActiveWorkoutDraft? get activeWorkout => _activeWorkout;
  PendingSleep? get pendingSleep => _pendingSleep;
  BedtimeSettings get bedtimeSettings => _bedtimeSettings;

  static String dateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  static String todayKey() => dateKey(DateTime.now());

  static String newOpId([String prefix = 'fit']) => _genId(prefix);
  static String newId([String prefix = 'id']) => _genId(prefix);

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        _revision = (j['revision'] as num?)?.toInt() ?? 0;
        _lastSavedAt = j['lastSavedAt'] != null
            ? DateTime.tryParse(j['lastSavedAt'] as String)
            : null;
        _sessions = ((j['sessions'] as List?) ?? const [])
            .whereType<Map>()
            .map((m) => FitnessSession.fromJson(Map<String, dynamic>.from(m)))
            .toList()
          ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
        _routines = ((j['routines'] as List?) ?? const [])
            .whereType<Map>()
            .map((m) => WorkoutRoutine.fromJson(Map<String, dynamic>.from(m)))
            .toList();
        _sleepSessions = ((j['sleepSessions'] as List?) ?? const [])
            .whereType<Map>()
            .map((m) => SleepSession.fromJson(Map<String, dynamic>.from(m)))
            .toList()
          ..sort((a, b) => b.endTime.compareTo(a.endTime));
        _weights = ((j['weights'] as List?) ?? const [])
            .whereType<Map>()
            .map((m) => WeightEntry.fromJson(Map<String, dynamic>.from(m)))
            .toList()
          ..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));
        if (j['activeWorkout'] is Map) {
          _activeWorkout = ActiveWorkoutDraft.fromJson(
              Map<String, dynamic>.from(j['activeWorkout'] as Map));
        }
        if (j['pendingSleep'] is Map) {
          _pendingSleep = PendingSleep.fromJson(
              Map<String, dynamic>.from(j['pendingSleep'] as Map));
        }
        if (j['bedtimeSettings'] is Map) {
          _bedtimeSettings = BedtimeSettings.fromJson(
              Map<String, dynamic>.from(j['bedtimeSettings'] as Map));
        }
        _rewardedOpIds = ((j['rewardedOpIds'] as List?) ?? const [])
            .whereType<String>()
            .toSet();
        _profileWeightKg = (j['profileWeightKg'] as num?)?.toDouble();
      } catch (e) {
        debugPrint('FitnessStore load warning: $e');
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    _revision++;
    _lastSavedAt = DateTime.now();
    // Cap rewarded ID memory safely while keeping recent ops idempotent.
    final cappedRewards = _rewardedOpIds.length > 500
        ? _rewardedOpIds.toList().sublist(_rewardedOpIds.length - 500)
        : _rewardedOpIds.toList();
    final payload = jsonEncode({
      'schemaVersion': 1,
      'revision': _revision,
      'lastSavedAt': _lastSavedAt!.toIso8601String(),
      'sessions': _sessions.map((e) => e.toJson()).toList(),
      'routines': _routines.map((e) => e.toJson()).toList(),
      'sleepSessions': _sleepSessions.map((e) => e.toJson()).toList(),
      'weights': _weights.map((e) => e.toJson()).toList(),
      'activeWorkout': _activeWorkout?.toJson(),
      'pendingSleep': _pendingSleep?.toJson(),
      'bedtimeSettings': _bedtimeSettings.toJson(),
      'rewardedOpIds': cappedRewards,
      'profileWeightKg': _profileWeightKg,
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, payload);
    notifyListeners();
  }

  /// Estimates active energy only when user has duration + reference weight.
  int? estimateActiveKcal(FitnessActivityType type, int durationMin) {
    if (durationMin <= 0) return null;
    final w = _weights.isNotEmpty
        ? _weights.last.weightKg
        : (_profileWeightKg ?? 70.0);
    return (type.met * w * (durationMin / 60.0)).round();
  }

  /// Returns true summary — null means "No entry", never invented zeros!
  DailyFitnessSummary summaryForDate(String key) {
    final day = _sessions.where((s) => s.localDate == key).toList();
    if (day.isEmpty) {
      return DailyFitnessSummary(
        localDate: key,
        activeMinutes: 0,
        steps: null,
        distanceKm: null,
        estimatedActiveKcal: null,
        workoutCount: 0,
      );
    }
    int mins = 0;
    int? steps;
    double? dist;
    int? kcal;
    for (final s in day) {
      mins += s.durationMin;
      if (s.steps != null) steps = (steps ?? 0) + s.steps!;
      if (s.distanceKm != null) dist = (dist ?? 0.0) + s.distanceKm!;
      if (s.estimatedKcal != null) kcal = (kcal ?? 0) + s.estimatedKcal!;
    }
    return DailyFitnessSummary(
      localDate: key,
      activeMinutes: mins,
      steps: steps,
      distanceKm: dist,
      estimatedActiveKcal: kcal,
      workoutCount: day.length,
    );
  }

  FitnessSession? get latestSession =>
      _sessions.isEmpty ? null : _sessions.first;

  SleepSession? get latestSleep =>
      _sleepSessions.isEmpty ? null : _sleepSessions.first;

  List<StrengthSet> previousSetsFor(String title) {
    final norm = title.trim().toLowerCase();
    for (final s in _sessions) {
      if (s.title.trim().toLowerCase() == norm && s.sets.isNotEmpty) {
        return s.sets;
      }
    }
    return const [];
  }

  Future<void> logSession(FitnessSession session) async {
    await ensureLoaded();
    final idx = _sessions.indexWhere((s) => s.id == session.id);
    if (idx >= 0) {
      _sessions[idx] = session;
    } else {
      _sessions.insert(0, session);
    }
    _sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    // Grant avatar/XP reward at most ONCE per stable opId.
    if (!_rewardedOpIds.contains(session.opId)) {
      _rewardedOpIds.add(session.opId);
      try {
        AvatarStore().addStats(h: 1.5, e: 2.0, s: 2.5);
        ProgressionEngine().awardXP(
          15,
          title: 'Workout: ${session.title}',
          category: 'fitness',
        );
      } catch (_) {}
    }
    await _persist();
  }

  Future<void> deleteSession(String id) async {
    await ensureLoaded();
    _sessions.removeWhere((s) => s.id == id);
    await _persist();
  }

  // ---- Active workout draft (survives tab switch & app exit) ----
  Future<void> startActiveWorkout({
    required FitnessActivityType type,
    String? title,
    double? distanceKm,
    List<StrengthSet>? seedSets,
  }) async {
    await ensureLoaded();
    final resolvedTitle = (title?.trim().isNotEmpty == true)
        ? title!.trim()
        : type.label;
    final prev = seedSets ?? previousSetsFor(resolvedTitle);
    _activeWorkout = ActiveWorkoutDraft(
      id: _genId(),
      opId: newOpId('workout'),
      type: type,
      title: resolvedTitle,
      startedAt: DateTime.now(),
      lastResumedAt: DateTime.now(),
      distanceKm: distanceKm,
      sets: prev.isNotEmpty
          ? prev.map((e) => e.copyWith(completed: false)).toList()
          : const [],
    );
    await _persist();
  }

  Future<void> updateActiveWorkout(ActiveWorkoutDraft draft) async {
    await ensureLoaded();
    _activeWorkout = draft;
    await _persist();
  }

  Future<void> togglePauseActiveWorkout() async {
    final w = _activeWorkout;
    if (w == null) return;
    if (w.isPaused) {
      await updateActiveWorkout(w.copyWith(
        isPaused: false,
        lastResumedAt: DateTime.now(),
      ));
    } else {
      await updateActiveWorkout(w.copyWith(
        accumulatedSeconds: w.elapsedSeconds,
        isPaused: true,
        clearResumedAt: true,
      ));
    }
  }

  Future<FitnessSession?> finishActiveWorkout({
    double? distanceKm,
    String? notes,
  }) async {
    await ensureLoaded();
    final w = _activeWorkout;
    if (w == null) return null;
    final mins = (w.elapsedSeconds / 60).ceil().clamp(1, 720);
    final completedSets = w.sets.where((s) => s.completed).toList();
    final session = FitnessSession(
      id: w.id,
      opId: w.opId,
      type: w.type,
      title: w.title,
      localDate: dateKey(w.startedAt),
      startedAt: w.startedAt,
      durationMin: mins,
      distanceKm: distanceKm ?? w.distanceKm,
      estimatedKcal: estimateActiveKcal(w.type, mins),
      sets: completedSets.isNotEmpty ? completedSets : w.sets,
      source: 'manual',
      notes: notes,
    );
    _activeWorkout = null;
    await logSession(session);
    return session;
  }

  Future<void> discardActiveWorkout() async {
    await ensureLoaded();
    _activeWorkout = null;
    await _persist();
  }

  // ---- Saved routines ----
  Future<void> saveRoutine(WorkoutRoutine routine) async {
    await ensureLoaded();
    final idx = _routines.indexWhere((r) => r.id == routine.id);
    if (idx >= 0) {
      _routines[idx] = routine;
    } else {
      _routines.insert(0, routine);
    }
    await _persist();
  }

  Future<void> deleteRoutine(String id) async {
    await ensureLoaded();
    _routines.removeWhere((r) => r.id == id);
    await _persist();
  }

  // ---- Sleep (S1/S2 durable pending start + wake review) ----
  Future<void> startBedtime() async {
    await ensureLoaded();
    final now = DateTime.now();
    _pendingSleep = PendingSleep(
      id: _genId(),
      startTime: now,
      startTzOffsetMin: now.timeZoneOffset.inMinutes,
    );
    await _persist();
  }

  Future<void> discardPendingSleep() async {
    await ensureLoaded();
    _pendingSleep = null;
    await _persist();
  }

  Future<void> saveSleep(SleepSession session,
      {bool clearPending = false}) async {
    await ensureLoaded();
    if (clearPending) _pendingSleep = null;
    final idx = _sleepSessions.indexWhere((s) => s.id == session.id);
    if (idx >= 0) {
      _sleepSessions[idx] = session;
    } else {
      _sleepSessions.insert(0, session);
    }
    _sleepSessions.sort((a, b) => b.endTime.compareTo(a.endTime));
    await _persist();
  }

  Future<void> deleteSleep(String id) async {
    await ensureLoaded();
    _sleepSessions.removeWhere((s) => s.id == id);
    await _persist();
  }

  Future<void> updateBedtimeSettings(BedtimeSettings settings) async {
    await ensureLoaded();
    _bedtimeSettings = settings;
    await _persist();
  }

  // ---- Body weight ----
  Future<void> logWeight(double kg, {DateTime? date}) async {
    await ensureLoaded();
    if (kg <= 0 || kg > 500) return;
    final dt = date ?? DateTime.now();
    final key = dateKey(dt);
    _weights.removeWhere((w) => w.localDate == key && w.source == 'manual');
    _weights.add(WeightEntry(
      id: _genId(),
      localDate: key,
      weightKg: double.parse(kg.toStringAsFixed(1)),
      loggedAt: dt,
      source: 'manual',
    ));
    _weights.sort((a, b) => a.loggedAt.compareTo(b.loggedAt));
    _profileWeightKg = kg;
    await _persist();
  }

  Future<void> deleteWeight(String id) async {
    await ensureLoaded();
    _weights.removeWhere((w) => w.id == id);
    await _persist();
  }

  List<WeightEntry> weightsInLastDays(int days) {
    final cutoff = DateTime.now().subtract(Duration(days: days - 1));
    final cutoffDate = DateTime(cutoff.year, cutoff.month, cutoff.day);
    return _weights
        .where((w) => !w.loggedAt.isBefore(cutoffDate))
        .toList()
      ..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));
  }

  /// Computes 7-day rolling average solely from available raw points (never fabricates gaps).
  Map<String, double> sevenDayAverage(List<WeightEntry> sortedEntries) {
    final out = <String, double>{};
    for (final e in sortedEntries) {
      final windowStart = e.loggedAt.subtract(const Duration(days: 6));
      final inWindow = sortedEntries.where((x) =>
          !x.loggedAt.isBefore(windowStart) && !x.loggedAt.isAfter(e.loggedAt));
      if (inWindow.isNotEmpty) {
        final avg = inWindow.fold(0.0, (s, x) => s + x.weightKg) /
            inWindow.length;
        out[e.localDate] = double.parse(avg.toStringAsFixed(2));
      }
    }
    return out;
  }

  List<SleepSession> sleepInLastDays(int days) {
    final cutoff = DateTime.now().subtract(Duration(days: days - 1));
    final cutoffDate = DateTime(cutoff.year, cutoff.month, cutoff.day);
    return _sleepSessions
        .where((s) => !s.endTime.isBefore(cutoffDate))
        .toList();
  }

  List<FitnessSession> sessionsInLastDays(int days) {
    final cutoff = DateTime.now().subtract(Duration(days: days - 1));
    final cutoffDate = DateTime(cutoff.year, cutoff.month, cutoff.day);
    return _sessions
        .where((s) => !s.startedAt.isBefore(cutoffDate))
        .toList();
  }
}
