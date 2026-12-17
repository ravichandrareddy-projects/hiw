// lib/screens/avatar_screen.dart — HIW Living Avatar (fifth screen).
//
// Full-screen real-time 3D viewport (Google Filament via Thermion) driven
// by the HIW Lifestyle Engine over data the app already stores. The gear
// (Settings → Profile), Gaming World and tester Update Log entries from
// the previous avatar screen are preserved exactly below.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../avatar/avatar_store.dart';
import '../avatar/living/avatar_asset_manager.dart';
import '../avatar/living/avatar_customization_store.dart';
import '../avatar/living/avatar_detail_sheets.dart';
import '../avatar/living/avatar_customization_sheet.dart';
import '../avatar/living/avatar_models.dart';
import '../avatar/living/avatar_progress_service.dart';
import '../avatar/living/avatar_viewer.dart';
import '../avatar/living/lifestyle_engine.dart';
import '../core/app_state.dart';
import '../core/nutrition_store.dart';
import '../core/tester_gate.dart';
import '../core/water_store.dart';
import '../services/daily_checkin_service.dart';
import '../themes/hiw_theme.dart';
import '../widgets/dev_theme_tools.dart';
import 'profile_screen.dart';
import 'update_log_screen.dart';

/// Backwards-compatible constructor (MainShell passes the three percents;
/// the screen also listens to AvatarStore live). [isActive] lets MainShell
/// pause all rendering/animation while another tab is showing.
class AvatarScreen extends StatefulWidget {
  final double healthPercent;
  final double energyPercent;
  final double staminaPercent;
  final bool isActive;

  const AvatarScreen({
    super.key,
    required this.healthPercent,
    required this.energyPercent,
    required this.staminaPercent,
    this.isActive = true,
  });

  @override
  State<AvatarScreen> createState() => _AvatarScreenState();
}

class _AvatarScreenState extends State<AvatarScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const _emerald = Color(0xFF0E9F6E);

  final _customStore = AvatarCustomizationStore();
  final _quickStore = AvatarQuickLogStore();
  final _progress = AvatarProgressService();
  final _engine = const AvatarLifestyleEngine();
  var _viewerKey = GlobalKey<AvatarViewerState>();
  int _assetRequest = 0;
  bool _storesReady = false;

  String? _userName;
  AvatarAssetInfo? _assetInfo;
  List<AvatarDaySnapshot> _snapshots = const [];
  int _checkInStreak = 0;
  bool _checkedInToday = false;

  LifestyleState? _manualState;
  LifestyleState? _lastAutoState;
  bool _closeUp = false;
  bool _autoSpin = false;
  double _yaw = 0;
  double _startZoom = 1;
  double _zoomLevel = 1.0; // 0.7 … 1.6
  int _resetNonce = 0;
  bool _engineFailed = false;
  int _celebrateTick = 0;
  AppLifecycleState _lifecycle = AppLifecycleState.resumed;

  late final AnimationController _spinCtrl = AnimationController(
      vsync: this, duration: const Duration(seconds: 14));

  bool get _paused => !widget.isActive || _lifecycle != AppLifecycleState.resumed;
  bool get _placeholderMode =>
      _assetInfo == null || _assetInfo!.uri == null || _engineFailed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _spinCtrl.addListener(() {
      if (mounted && _autoSpin && _placeholderMode && !_paused) {
        setState(() => _yaw = _spinCtrl.value * 2 * math.pi);
      }
    });
    unawaited(_init());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _spinCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    setState(() => _lifecycle = s);
  }

  @override
  void didUpdateWidget(AvatarScreen old) {
    super.didUpdateWidget(old);
    if (!old.isActive && widget.isActive) {
      unawaited(_saveSnapshot());
      if (_engineFailed) {
        _viewerKey = GlobalKey<AvatarViewerState>();
        _engineFailed = false;
      }
      if (_storesReady && _assetInfo == null) unawaited(_resolveAsset());
    }
  }

  Future<void> _init() async {
    try {
      await WaterStore().init();
    } catch (_) {}
    await Future.wait([
      _customStore.load(),
      _quickStore.load(),
    ]);
    // First run: default the character to the profile sex when known.
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!prefs.containsKey('livingAvatarCustomizationV1')) {
        final sex = (await AppState.getSex() ?? '').toLowerCase();
        if (sex.contains('female') || sex.contains('woman')) {
          await _customStore.update(_customStore.value
              .copyWith(gender: AvatarGender.female));
        }
      }
    } catch (_) {}
    _userName = await AppState.getUsername();
    _checkInStreak = await DailyCheckInService().currentCheckInStreak();
    _checkedInToday = await DailyCheckInService().hasCheckedInToday();
    _snapshots = await _progress.load();
    if (!mounted) return;
    _storesReady = true;
    if (widget.isActive) await _resolveAsset();
    if (!mounted) return;
    setState(() {});
    await _saveSnapshot();
  }

  Future<void> _resolveAsset() async {
    final request = ++_assetRequest;
    final info = await AvatarAssetManager.instance
        .resolve(_customStore.value.gender);
    if (!mounted || request != _assetRequest) return;
    setState(() {
      if (info.uri != _assetInfo?.uri || info.version != _assetInfo?.version || _engineFailed) {
        _viewerKey = GlobalKey<AvatarViewerState>();
      }
      _assetInfo = info;
      _engineFailed = false;
    });
  }

  LifestyleInput _buildInput() {
    final nutrition = NutritionStore();
    final avatar = AvatarStore().avatar;
    final q = _quickStore.today;
    final hasHistory = nutrition.totalCalories > 0 ||
        WaterStore().waterTicks > 0 ||
        _checkedInToday ||
        avatar.health > 0 ||
        avatar.energy > 0 ||
        q.reportedEnergy != null ||
        q.reportedRecovery != null;
    return LifestyleInput(
      avatarHealth: avatar.health,
      avatarEnergy: avatar.energy,
      stamina: AvatarStore().dailyStaminaPreview,
      hasAvatarHistory: hasHistory,
      caloriesToday: nutrition.totalCalories,
      calorieTarget: nutrition.dailyTargetCalories,
      proteinG: nutrition.totalProtein,
      proteinTargetG: nutrition.proteinTargetG,
      waterTicks: WaterStore().waterTicks,
      sleepHours: q.sleepHours,
      activityMinutes: q.activityMinutes,
      reportedEnergy: q.reportedEnergy,
      reportedRecovery: q.reportedRecovery,
      checkInStreak: _checkInStreak,
      checkedInToday: _checkedInToday,
    );
  }

  Future<void> _saveSnapshot() async {
    try {
      final input = _buildInput();
      if (!input.hasAvatarHistory && input.caloriesToday == 0) return;
      final result = _engine.compute(input);
      final snap = AvatarDaySnapshot(
        date: AvatarProgressService.dateKey(DateTime.now()),
        stateLabel: result.state.label,
        health: input.avatarHealth,
        energy: input.avatarEnergy,
        calories: input.caloriesToday,
        waterTicks: input.waterTicks,
        sleepHours: input.sleepHours,
        activityMinutes: input.activityMinutes,
      );
      final all = await _progress.upsertToday(snap);
      if (mounted) setState(() => _snapshots = all);
    } catch (_) {}
  }

  void _maybeCelebrate(LifestyleState auto) {
    final prev = _lastAutoState;
    _lastAutoState = auto;
    if (prev != null &&
        prev != auto &&
        (auto == LifestyleState.highEnergy ||
            auto == LifestyleState.active) &&
        _manualState == null) {
      _celebrateTick++;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _viewerKey.currentState?.playCelebration();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = HiwTheme.of(context);
    const studio = Color(0xFF45555D);
    return ListenableBuilder(
      listenable: Listenable.merge([AvatarStore(), _customStore, _quickStore]),
      builder: (context, _) {
        final input = _buildInput();
        final result = _engine.compute(input);
        _maybeCelebrate(result.state);
        final effective = _manualState ?? result.state;
        final customization = _customStore.value;
        final placeholder = _placeholderMode;
        final stats = AvatarStore();
        final character = customization.gender == AvatarGender.male ? 'Adam' : 'Eve';
        return ColoredBox(
          color: studio,
          child: SafeArea(
            bottom: false,
            child: Stack(fit: StackFit.expand, children: [
              Positioned.fill(
                top: 34, bottom: 132.h,
                child: AvatarViewer(
                  key: _viewerKey,
                  assetUri: placeholder ? null : _assetInfo!.uri,
                  customization: customization,
                  state: effective,
                  paused: _paused,
                  spinning: _autoSpin,
                  closeUp: _closeUp,
                  resetNonce: _resetNonce,
                  stageColor: studio,
                  placeholderYaw: _yaw,
                  placeholderZoom: _zoomLevel,
                  onEngineFailed: () {
                    if (mounted) setState(() => _engineFailed = true);
                  },
                ),
              ),
              if (placeholder)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onScaleStart: (_) => _startZoom = _zoomLevel,
                  onScaleUpdate: (event) => setState(() {
                    _yaw += event.focalPointDelta.dx * .012;
                    _zoomLevel = (_startZoom * event.scale).clamp(.7, 1.6);
                  }),
                ),
              const IgnorePointer(child: DecoratedBox(
                decoration: BoxDecoration(gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  stops: [0, .16, .68, 1],
                  colors: [Color(0xA50A1720), Colors.transparent, Colors.transparent, Color(0xEA101D24)],
                )),
              )),
              if (_celebrateTick > 0)
                IgnorePointer(child: _CelebrationBurst(key: ValueKey(_celebrateTick))),
              Positioned(top: 6, left: 16, right: 6,
                child: Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(character, style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800)),
                    Text(effective.label, style: const TextStyle(color: Color(0xFFD0E9E4), fontSize: 12)),
                  ])),
                  IconButton(tooltip: 'Lifestyle & progress', color: Colors.white,
                    onPressed: () => _details(input, result.indicators, t),
                    icon: const Icon(Icons.insights_rounded)),
                  IconButton(tooltip: 'Settings', color: Colors.white,
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
                    icon: const Icon(Icons.settings_outlined)),
                ])),
              Positioned(left: 10, top: _closeUp ? null : 78, bottom: _closeUp ? 159.h : null,
                child: Flex(direction: _closeUp ? Axis.horizontal : Axis.vertical,
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _meter('Health', Icons.favorite_rounded, stats.avatar.health, AvatarStore.maxHealth, const Color(0xFF42E4AC)),
                  _meter('Energy', Icons.bolt_rounded, stats.avatar.energy, AvatarStore.maxEnergy, const Color(0xFFFFC859)),
                  _meter('Stamina', Icons.water_drop_rounded, stats.dailyStaminaPreview, AvatarStore.maxStamina, const Color(0xFF6CC2FF)),
                ])),
              Positioned(right: 11, bottom: 164.h, child: Column(children: [
                _railButton(icon: _closeUp ? Icons.person_rounded : Icons.face_rounded,
                    tooltip: _closeUp ? 'Full body' : 'Face close-up', active: _closeUp,
                    onTap: () => setState(() => _closeUp = !_closeUp)),
                _railButton(icon: Icons.rotate_right_rounded, tooltip: 'Auto-rotate', active: _autoSpin,
                    onTap: () => setState(() {
                      _autoSpin = !_autoSpin;
                      if (_autoSpin && placeholder) {
                        _spinCtrl.repeat();
                      } else {
                        _spinCtrl.stop();
                      }
                    })),
                _railButton(icon: Icons.center_focus_strong_rounded, tooltip: 'Reset camera',
                    onTap: () => setState(() {
                      _autoSpin = _closeUp = false;
                      _spinCtrl.stop();
                      _yaw = 0;
                      _zoomLevel = 1;
                      _resetNonce++;
                    })),
              ])),
              Positioned(bottom: 98.h, left: 16, right: 16, child: Row(children: [
                Expanded(child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: _emerald, foregroundColor: Colors.white,
                    minimumSize: const Size(0, 46)),
                  onPressed: () => _openCustomization(customization),
                  icon: const Icon(Icons.checkroom_outlined), label: const Text('Customize avatar'),
                )),
                const SizedBox(width: 12),
                IconButton.filledTonal(tooltip: 'Enter Gaming World',
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _GamingWorldStub())),
                  icon: const Icon(Icons.sports_esports_outlined)),
              ])),
            ]),
          ),
        );
      },
    );
  }

  Widget _meter(String label, IconData icon, double value, double max, Color tint) {
    return Container(
      width: math.min(91.0, (MediaQuery.sizeOf(context).width - 90) / 3),
      margin: const EdgeInsets.only(bottom: 7, right: 5),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(color: const Color(0xBD12222C), borderRadius: BorderRadius.circular(12)),
      child: TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 460),
        tween: Tween(end: value), curve: Curves.easeOut,
        builder: (context, current, _) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 14, color: tint), const SizedBox(width: 4),
            Flexible(child: FittedBox(child: Text(label, style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12)))),
          ]),
          const SizedBox(height: 6),
          LinearProgressIndicator(value: (current / max).clamp(0, 1), color: tint,
            backgroundColor: Colors.white24, minHeight: 4, borderRadius: BorderRadius.circular(4)),
          const SizedBox(height: 4),
          FittedBox(child: Text('${current.toStringAsFixed(1)} / ${max.round()}',
            style: const TextStyle(color: Colors.white, fontSize: 11))),
        ]),
      ),
    );
  }

  void _details(LifestyleInput input, List<WellnessIndicator> indicators,
      HiwTheme theme) {
    showModalBottomSheet<void>(context: context, isScrollControlled: true, showDragHandle: true,
      builder: (sheet) => SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.timeline_rounded),
            title: const Text('Progress timeline'),
            subtitle: _userName == null ? null : Text(_userName!),
            onTap: () => showAvatarProgressSheet(context, snapshots: _snapshots,
                checkInStreak: _checkInStreak, checkedInToday: _checkedInToday),
          ),
          Wrap(spacing: 6, children: [
            for (final state in <LifestyleState?>[null,...LifestyleState.values])
              ChoiceChip(label: Text(state?.label ?? 'Auto'), selected: state == _manualState,
                onSelected: (_) {
                  setState(() => _manualState = state);
                  Navigator.pop(sheet);
                }),
          ]),
          const SizedBox(height: 12),
          GridView.count(crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.8, mainAxisSpacing: 8, crossAxisSpacing: 8,
              children: [for (final indicator in indicators) _indicatorTile(context,indicator,input,theme)]),
          FutureBuilder<bool>(future: TesterGate.isTesterMode(), builder: (ctx,snap) {
            if (snap.data != true) return const SizedBox.shrink();
            return Wrap(children: [
              TextButton(onPressed: () => showDevThemeTools(context),child: const Text('Dev theme tools')),
              TextButton(onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const UpdateLogScreen())), child: const Text('View Update Log')),
            ]);
          }),
        ]),
      )),
    );
  }

  Widget _railButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Tooltip(
        message: tooltip,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 40.r,
            height: 40.r,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active
                  ? _emerald
                  : Colors.black.withValues(alpha: 0.42),
              border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
            ),
            child: Icon(icon, color: Colors.white, size: 20.sp),
          ),
        ),
      ),
    );
  }

  Widget _indicatorTile(
      BuildContext context, WellnessIndicator ind, LifestyleInput input, HiwTheme t) {
    final accent = _emerald;
    return GestureDetector(
      onTap: () => showIndicatorDetailSheet(
        context,
        indicator: ind,
        input: input,
        quickLog: _quickStore.today,
        onQuickSave: (log) async {
          await _quickStore.save(
            sleepHours: log.sleepHours,
            activityMinutes: log.activityMinutes,
            reportedEnergy: log.reportedEnergy,
            reportedRecovery: log.reportedRecovery,
          );
          await _saveSnapshot();
        },
      ),
      child: Container(
        padding: EdgeInsets.all(9.r),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.r),
          color: t.cardBackground.withValues(alpha: t.isMinimal ? 1 : 0.92),
          border: Border.all(color: t.cardStroke),
          boxShadow: t.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(ind.icon,
                    size: 16.sp, color: ind.hasData ? accent : t.mutedColor),
                SizedBox(width: 5.w),
                Expanded(
                  child: Text(
                    ind.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                      color: t.inkColor,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              ind.valueLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w800,
                color: ind.hasData ? t.inkColor : t.mutedColor,
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(4.r),
              child: LinearProgressIndicator(
                value: ind.value01 ?? 0,
                minHeight: 4,
                backgroundColor: t.mutedColor.withValues(alpha: 0.18),
                valueColor: AlwaysStoppedAnimation(
                    ind.hasData ? accent : t.mutedColor.withValues(alpha: 0.4)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCustomization(AvatarCustomization current) async {
    final info = _assetInfo ??
        const AvatarAssetInfo(
            source: AvatarAssetSource.none, uri: null, sizeBytes: 0, version: '');
    await showAvatarCustomizationSheet(
      context,
      initial: current,
      assetInfo: info,
      downloadConfigured: AvatarAssetManager.downloadConfigured,
      onChanged: (next) async {
        final changedCharacter = next.gender != _customStore.value.gender;
        await _customStore.update(next);
        if (changedCharacter && mounted) await _resolveAsset();
        if (!mounted) return;
        setState(() {});
      },
      onDownload: (onProgress) async {
        try {
          await AvatarAssetManager.instance
              .download(_customStore.value.gender, onProgress: onProgress);
          await _resolveAsset();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Character pack downloaded — available offline.')),
          );
        } on AvatarAssetException catch (e) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message)),
          );
        } catch (_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Download failed. Check your connection and retry.')),
          );
        }
      },
      onClearCache: () async {
        await AvatarAssetManager.instance.clearCache(_customStore.value.gender);
        await _resolveAsset();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Downloaded pack removed — built-in character restored.')),
        );
      },
    );
  }
}

/// Small confetti-style burst shown when the auto state improves to
/// High Energy / Active. Pure overlay — never covers the avatar for long.
class _CelebrationBurst extends StatelessWidget {
  const _CelebrationBurst({super.key});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1400),
      builder: (context, t, _) {
        if (t >= 1) return const SizedBox.shrink();
        final cx = MediaQuery.of(context).size.width / 2;
        final cy = MediaQuery.of(context).size.height * 0.32;
        final rnd = math.Random(42);
        return Stack(
          children: List.generate(16, (i) {
            final angle = (i / 16) * 2 * math.pi + rnd.nextDouble() * 0.3;
            final dist = (60 + rnd.nextDouble() * 90) * t;
            final colors = [
              const Color(0xFF22C55E),
              const Color(0xFF14B8A6),
              const Color(0xFFF59E0B),
              const Color(0xFFFACC15),
            ];
            return Positioned(
              left: cx + math.cos(angle) * dist - 4,
              top: cy + math.sin(angle) * dist * 0.7 - 4,
              child: Opacity(
                opacity: (1 - t).clamp(0.0, 1.0),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: i % 2 == 0 ? BoxShape.circle : BoxShape.rectangle,
                    color: colors[i % colors.length],
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

/// Gaming World placeholder — follows the active theme. (Preserved.)
class _GamingWorldStub extends StatelessWidget {
  const _GamingWorldStub();

  @override
  Widget build(BuildContext context) {
    final t = HiwTheme.of(context);
    final accent = Theme.of(context).primaryColor;
    return Scaffold(
      backgroundColor: t.isMinimal ? null : Colors.black,
      appBar: AppBar(
        title: Text('Gaming World', style: TextStyle(color: t.inkColor)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: t.inkColor),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sports_esports, size: 72.r, color: accent),
            SizedBox(height: 16.h),
            Text(
              'Gaming World\nComing Soon 🎮',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: t.inkColor,
                fontSize: 22.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 12.h),
            Text(
              'Stay tuned for interactive avatar worlds!',
              style: TextStyle(color: t.mutedColor, fontSize: 14.sp),
            ),
          ],
        ),
      ),
    );
  }
}
