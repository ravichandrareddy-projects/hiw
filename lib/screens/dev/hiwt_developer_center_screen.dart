// lib/screens/dev/hiwt_developer_center_screen.dart
// HIWT Developer Center (Phase 7 — strictly exclusive to testing flavor HIWT).
// Excluded from production HIW builds.
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../avatar/avatar_store.dart';
import '../../config/app_flavor.dart';
import '../../core/local_log_store.dart';
import '../../core/progression_engine.dart';
import '../../core/voice/meal_draft_parser.dart';
import '../../core/voice/voice_bridge.dart';
import '../../core/voice/voice_models.dart';
import '../../themes/hiw_theme.dart';
import '../../widgets/voice_draft_sheet.dart';

class HiwtDeveloperCenterScreen extends StatefulWidget {
  const HiwtDeveloperCenterScreen({super.key});

  @override
  State<HiwtDeveloperCenterScreen> createState() =>
      _HiwtDeveloperCenterScreenState();
}

class _HiwtDeveloperCenterScreenState extends State<HiwtDeveloperCenterScreen> {
  final _voiceBridge = VoiceBridge();
  final _db = LocalLogStore();
  final _fixtureCtrl = TextEditingController(
    text:
        'I ate rice with 25 grams of chicken, 100 grams of curd, a banana and drank 500 ml of water.',
  );

  VoiceCapability? _cap;
  Map<String, dynamic> _diag = const {};
  Map<String, dynamic> _summary = const {};
  Map<String, dynamic> _globalStatus = const {};
  final List<String> _logs = [];
  int? _summaryMs;
  int? _lookupMs;
  int? _parseMs;
  double _avgFps = 0;
  int _frameSamples = 0;
  double _frameSumMs = 0;
  String _widgetTheme = 'dark';
  bool _widgetAnim = true;
  bool _busy = false;
  late final DateTime _openedAt;

  @override
  void initState() {
    super.initState();
    _openedAt = DateTime.now();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _refresh();
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _fixtureCtrl.dispose();
    super.dispose();
  }

  void _onTimings(List<FrameTiming> timings) {
    for (final ft in timings) {
      final ms = ft.totalSpan.inMicroseconds / 1000.0;
      if (ms > 0) {
        _frameSumMs += ms;
        _frameSamples++;
      }
    }
    if (_frameSamples > 0 && mounted) {
      final avgMs = _frameSumMs / _frameSamples;
      _avgFps = (1000.0 / avgMs).clamp(1.0, 120.0);
    }
  }

  Future<void> _refresh() async {
    final cap = await _voiceBridge.checkCapability();
    final sw = Stopwatch()..start();
    Map<String, dynamic> sum = const {};
    Map<String, dynamic> diag = const {};
    Map<String, dynamic> gStat = const {};
    try {
      sum = await _db.getTodaySummary();
      diag = await _db.getDiagnostics();
      gStat = await _db.getGlobalIndexStatus();
    } catch (_) {}
    sw.stop();
    if (!mounted) return;
    setState(() {
      _cap = cap;
      _summary = sum;
      _diag = diag;
      _globalStatus = gStat;
      _summaryMs = sw.elapsedMilliseconds;
    });
  }

  Future<void> _runTieredLookupBenchmark() async {
    final sw = Stopwatch()..start();
    final hits = await _db.searchTieredFoods('chicken biryani', limit: 10);
    sw.stop();
    setState(() {
      _lookupMs = sw.elapsedMilliseconds;
      _logs.insert(
        0,
        'Lookup "chicken biryani" -> ${hits.length} hits in ${_lookupMs}ms (tier=${hits.isNotEmpty ? hits.first['tier'] : 'none'})',
      );
    });
  }

  void _inspectFixture() {
    final sw = Stopwatch()..start();
    final d = MealDraftParser.parse(_fixtureCtrl.text);
    sw.stop();
    final unmatched = d.foods.where((f) => f.unmatched).map((f) => f.name).toList();
    final missing =
        d.foods.where((f) => f.needsQuantity).map((f) => f.name).toList();
    setState(() {
      _parseMs = sw.elapsedMilliseconds;
      _logs.insert(
        0,
        'Parsed in ${_parseMs}ms: ${d.foods.length} foods, ${d.totalWaterMl}ml water, '
        '${d.totalCalories} kcal, opId=${d.opId}, missingQty=$missing, unmatched=$unmatched',
      );
    });
  }

  Future<void> _runDupAndUndoTest() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final opId = 'hiwt_selftest_${DateTime.now().millisecondsSinceEpoch}';
      final today = LocalLogStore.todayKey();
      final r1 = await _db.commitBundle(
        opId: opId,
        localDate: today,
        mealType: 'snack',
        source: 'hiwt_selftest',
        items: const [
          {'name': 'Test Banana', 'qty': 1.0, 'unit': 'piece', 'weightG': 118, 'calories': 105, 'protein': 1.3, 'carbs': 27.0, 'fats': 0.4, 'fiber': 3.1}
        ],
        waterMl: 250,
      );
      final r2 = await _db.commitBundle(
        opId: opId,
        localDate: today,
        mealType: 'snack',
        source: 'hiwt_selftest',
        items: const [
          {'name': 'Test Banana', 'qty': 1.0, 'unit': 'piece', 'weightG': 118, 'calories': 105, 'protein': 1.3, 'carbs': 27.0, 'fats': 0.4, 'fiber': 3.1}
        ],
        waterMl: 250,
      );
      final undo = await _db.undoOperation(opId);
      setState(() {
        _logs.insert(
          0,
          'Self-test opId=$opId | r1.applied=${r1.applied} | dup.alreadyApplied=${r2.alreadyApplied} | '
          'undo.undone=${undo.undone} | reversedXP=${undo.reversedXpDelta}',
        );
      });
      await _refresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (AppFlavor.isProduction) {
      return const Scaffold(
        body: Center(child: Text('Unavailable in production builds.')),
      );
    }

    final t = HiwTheme.of(context);
    final avatar = AvatarStore().avatar;
    final rssMb = (ProcessInfo.currentRss / (1024 * 1024)).toStringAsFixed(1);
    final rewards = (_diag['rewardTotals'] as Map?) ?? const {};
    final openMs = DateTime.now().difference(_openedAt).inMilliseconds;

    return Scaffold(
      appBar: AppBar(
        title: const Text('HIWT Developer Center'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _refresh,
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.all(16.r),
        children: [
          _banner(t),
          SizedBox(height: 14.h),

          _section('Speech Recognition & Live Voice Lab', t),
          _card(
            t,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _cap == null
                      ? 'Checking…'
                      : 'API ${_cap!.apiLevel} • On-device: ${_cap!.onDeviceAvailable}\n'
                          'Locale: ${_cap!.activeLocale} • Installed EN: ${_cap!.installedEnglishLocales}\n'
                          'Can listen offline: ${_cap!.canListenOffline}\n'
                          'Status: ${_cap!.userMessage}',
                  style: TextStyle(color: t.inkColor, fontSize: 12.sp),
                ),
                SizedBox(height: 10.h),
                TextField(
                  controller: _fixtureCtrl,
                  maxLines: 2,
                  style: TextStyle(color: t.inkColor, fontSize: 12.sp),
                  decoration: InputDecoration(
                    labelText: 'Synthetic English test sentence',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r)),
                  ),
                ),
                SizedBox(height: 8.h),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => showVoiceDraftSheet(
                        context,
                        source: 'hiwt_voice_lab',
                        onSaved: _refresh,
                      ),
                      icon: const Icon(Icons.mic_rounded),
                      label: const Text('Live Mic Sheet'),
                    ),
                    OutlinedButton(
                      onPressed: _inspectFixture,
                      child: const Text('Inspect Parse'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: 14.h),

          _section('3.5M Global Food Database & SQLite WAL', t),
          _card(
            t,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Global 3.5M FTS4: ready=${_globalStatus['ready']} • '
                  'extracting=${_globalStatus['extracting']} • '
                  'rows=${_globalStatus['totalRows'] ?? 0}\n'
                  'DB v${_diag['dbVersion'] ?? 2} • ${_diag['dbSizeBytes'] ?? 0} B • '
                  'ops=${_diag['operationsCount'] ?? 0} • meals=${_diag['activeMealsCount'] ?? 0} • '
                  'water=${_diag['activeWaterEntriesCount'] ?? 0}\n'
                  'recent=${_diag['recentFoodsCount'] ?? 0} • fav=${_diag['favoriteFoodsCount'] ?? 0} • '
                  'quick=${_diag['quickLookupCount'] ?? 0}\n'
                  'Lookup latency: ${_lookupMs ?? '-'} ms • Summary: ${_summaryMs ?? '-'} ms • Parse: ${_parseMs ?? '-'} ms',
                  style: TextStyle(color: t.inkColor, fontSize: 12.sp),
                ),
                SizedBox(height: 8.h),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: [
                    OutlinedButton(
                      onPressed: () async {
                        await _db.ensureGlobalIndex();
                        await _refresh();
                      },
                      child: const Text('Unpack 3.5M Index'),
                    ),
                    OutlinedButton(
                      onPressed: _runTieredLookupBenchmark,
                      child: const Text('Benchmark Search'),
                    ),
                    OutlinedButton(
                      onPressed: _busy ? null : _runDupAndUndoTest,
                      child: const Text('Run Dup + Undo Test'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: 14.h),

          _section('Widget Inspector & Theme / Animation Lab', t),
          _card(
            t,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Last opId: ${_summary['lastOpId'] ?? '-'}\n'
                  'Today: ${_summary['eatenKcal'] ?? 0} kcal • ${_summary['proteinG'] ?? 0}g P • '
                  '${_summary['carbsG'] ?? 0}g C • ${_summary['fatsG'] ?? 0}g F • '
                  '${_summary['fiberG'] ?? 0}g Fib • ${_summary['waterMl'] ?? 0} ml',
                  style: TextStyle(color: t.inkColor, fontSize: 12.sp),
                ),
                SizedBox(height: 8.h),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: [
                    OutlinedButton(
                      onPressed: () => _db.simulateWidgetDraft(_fixtureCtrl.text),
                      child: const Text('Preview REVIEW'),
                    ),
                    OutlinedButton(
                      onPressed: () => _db.refreshWidget(
                        mode: 'unavailable',
                        unavailableReason: 'offline_pack_missing',
                        message: 'HIWT test: offline English pack missing.',
                      ),
                      child: const Text('Preview ERROR'),
                    ),
                    OutlinedButton(
                      onPressed: () => _db.clearWidgetDraft(),
                      child: const Text('Reset TODAY'),
                    ),
                    FilterChip(
                      label: const Text('Widget Anim'),
                      selected: _widgetAnim,
                      onSelected: (v) async {
                        setState(() => _widgetAnim = v);
                        await _db.setWidgetStyle(
                          themeMode: _widgetTheme,
                          animationsEnabled: _widgetAnim,
                        );
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Dark'),
                      selected: _widgetTheme == 'dark',
                      onSelected: (_) async {
                        setState(() => _widgetTheme = 'dark');
                        await _db.setWidgetStyle(
                          themeMode: _widgetTheme,
                          animationsEnabled: _widgetAnim,
                        );
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Minimal'),
                      selected: _widgetTheme == 'minimal',
                      onSelected: (_) async {
                        setState(() => _widgetTheme = 'minimal');
                        await _db.setWidgetStyle(
                          themeMode: _widgetTheme,
                          animationsEnabled: _widgetAnim,
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: 14.h),

          _section('Avatar Sync & Performance Telemetry', t),
          _card(
            t,
            Text(
              'Avatar: H=${avatar.health.toStringAsFixed(1)} • E=${avatar.energy.toStringAsFixed(1)} • '
              'S=${avatar.stamina.toStringAsFixed(1)} • XP=${ProgressionEngine().totalXP} (Lv ${ProgressionEngine().currentLevel})\n'
              'Ledger totals: H=${rewards['healthDelta'] ?? 0} • E=${rewards['energyDelta'] ?? 0} • '
              'S=${rewards['staminaDelta'] ?? 0} • XP=${rewards['xpTotal'] ?? 0} • events=${rewards['activeRewardEvents'] ?? 0}\n'
              'RAM (RSS): $rssMb MB • Avg FPS: ${_avgFps > 0 ? _avgFps.toStringAsFixed(1) : '-'} • '
              'Dev open elapsed: ${openMs}ms',
              style: TextStyle(color: t.inkColor, fontSize: 12.sp),
            ),
          ),

          if (_logs.isNotEmpty) ...[
            SizedBox(height: 14.h),
            _section('Diagnostic Log', t),
            _card(
              t,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _logs
                    .take(10)
                    .map((l) => Padding(
                          padding: EdgeInsets.only(bottom: 6.h),
                          child: Text(
                            l,
                            style: TextStyle(
                              color: t.mutedColor,
                              fontSize: 11.sp,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _banner(HiwTheme t) => Container(
        padding: EdgeInsets.all(12.r),
        decoration: BoxDecoration(
          color: Colors.amber.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: Colors.amber.withValues(alpha: 0.5)),
        ),
        child: Text(
          'HIWT SANDBOX • com.valtooy.hiw.test • Completely isolated from production HIW.',
          style: TextStyle(
            color: t.inkColor,
            fontSize: 12.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      );

  Widget _section(String text, HiwTheme t) => Padding(
        padding: EdgeInsets.only(bottom: 6.h),
        child: Text(
          text,
          style: TextStyle(
            color: t.accentColor,
            fontSize: 13.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
      );

  Widget _card(HiwTheme t, Widget child) => Container(
        padding: EdgeInsets.all(14.r),
        decoration: BoxDecoration(
          color: t.cardBackground,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: t.cardStroke),
        ),
        child: child,
      );
}
