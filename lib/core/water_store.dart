import 'package:hive/hive.dart';
import 'local_log_store.dart';

class WaterStore {
  // 🔒 SINGLETON
  static final WaterStore _instance = WaterStore._internal();
  factory WaterStore() => _instance;
  WaterStore._internal();

  static const String boxName = 'waterBox';

  static const String keyDate = 'date';
  static const String keyTicks = 'ticks';
  static const String keyLastLog = 'lastLog';

  Box? _box;

  // -------------------------
  // INIT (SAFE, IDENTITY-BASED)
  // -------------------------
  Future<void> init() async {
    if (_box != null) return; // ✅ already initialized

    if (Hive.isBoxOpen(boxName)) {
      _box = Hive.box(boxName);
    } else {
      _box = await Hive.openBox(boxName);
    }

    _ensureToday();
  }

  bool get _ready => _box != null;

  // -------------------------
  // GETTERS
  // -------------------------
  int get waterTicks =>
      _ready ? _box!.get(keyTicks, defaultValue: 0) : 0;

  DateTime? get lastLoggedTime {
    if (!_ready) return null;
    final v = _box!.get(keyLastLog);
    if (v == null) return null;
    return DateTime.tryParse(v);
  }

  // -------------------------
  // LOCKED HOURLY WATER REWARD RULE (DO NOT MODIFY)
  // Original baseline `eddd620`:
  //   • 60-minute cooldown between stamina rewards (+1.0 stamina each).
  //   • Daily reward cap = 16 ticks/day.
  //   • Actual hydration ml in SQLite is ALWAYS saved regardless of cooldown.
  // -------------------------
  bool canLogNow() {
    final last = lastLoggedTime;
    if (last == null) return true;
    return DateTime.now().difference(last).inMinutes >= 60;
  }

  /// Minutes left until the next hourly stamina reward (0 when ready now).
  int minutesUntilNextReward() {
    final last = lastLoggedTime;
    if (last == null) return 0;
    final elapsed = DateTime.now().difference(last).inMinutes;
    return (60 - elapsed).clamp(0, 60);
  }

  /// Called when water is logged from the widget or voice bundle so WaterStore
  /// hourly ticks and Avatar stamina stay perfectly in sync (max 16/day, 60m cooldown).
  Future<bool> recordExternalRewardTick({DateTime? at}) async {
    await init();
    if (!_ready) return false;
    _ensureToday();
    if (waterTicks >= 16) return false;
    final now = at ?? DateTime.now();
    final last = lastLoggedTime;
    if (last != null && now.difference(last).inMinutes < 60) return false;
    await _box!.put(keyTicks, waterTicks + 1);
    await _box!.put(keyLastLog, now.toIso8601String());
    return true;
  }

  /// Log actual hydration in millilitres via the single SQLite writer.
  /// Always succeeds regardless of stamina reward cooldown (PRD §7).
  Future<CommitResult> logWaterMl(int volumeMl, {String source = 'app'}) async {
    final opId = LocalLogStore.newOpId('water');
    return LocalLogStore().commitWater(
      opId: opId,
      localDate: LocalLogStore.todayKey(),
      volumeMl: volumeMl,
      source: source,
    );
  }

  // -------------------------
  // LOG WATER (legacy glass tick API kept compatible)
  // -------------------------
  Future<bool> logWater() async {
    if (!_ready) return false;

    _ensureToday();

    // Always persist 250 ml hydration into SQLite (decoupled from reward cap).
    await logWaterMl(250, source: 'app_legacy_tick');

    if (waterTicks >= 16) return false; // Game reward cap only
    if (!canLogNow()) return false;

    await _box!.put(keyTicks, waterTicks + 1);
    await _box!.put(keyLastLog, DateTime.now().toIso8601String());
    return true;
  }

  // -------------------------
  // DAY RESET
  // -------------------------
  void _ensureToday() {
    final today = _todayKey();
    final saved = _box!.get(keyDate);

    if (saved != today) {
      _box!.put(keyDate, today);
      _box!.put(keyTicks, 0);
      _box!.put(keyLastLog, null);
    }
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }
}
