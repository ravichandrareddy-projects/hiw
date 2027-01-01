import 'package:flutter/services.dart' as native;
import 'package:permission_handler/permission_handler.dart';
// lib/widgets/voice_draft_sheet.dart
// Reusable, low-end friendly offline English voice & typed draft sheet.
// Shares the exact same VoiceBridge, MealDraftParser, and LocalLogStore single writer.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../config/app_flavor.dart';
import '../core/food_item.dart';
import '../core/local_log_store.dart';
import '../core/local_sync_bridge.dart';
import '../core/nutrition_store.dart';
import '../core/history_store.dart';
import '../core/health_engine.dart';
import '../core/progression_engine.dart';
import '../avatar/avatar_logic.dart';
import '../avatar/avatar_store.dart';
import '../core/water_store.dart';
import '../core/voice/voice_bridge.dart';
import '../core/voice/voice_draft_controller.dart';
import '../core/voice/voice_models.dart';
import '../themes/hiw_theme.dart';

Future<bool> showVoiceDraftSheet(
  BuildContext context, {
  String source = 'app_voice',
  String? initialText,
  VoidCallback? onSaved,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => VoiceDraftSheet(
      source: source,
      initialText: initialText,
      onSaved: onSaved,
    ),
  );
  return saved == true;
}

class VoiceDraftSheet extends StatefulWidget {
  final String source;
  final String? initialText;
  final VoidCallback? onSaved;

  const VoiceDraftSheet({
    super.key,
    this.source = 'app_voice',
    this.initialText,
    this.onSaved,
  });

  @override
  State<VoiceDraftSheet> createState() => _VoiceDraftSheetState();
}

class _VoiceDraftSheetState extends State<VoiceDraftSheet> {
  final _bridge = VoiceBridge();
  final _draftCtrl = VoiceDraftController();
  final _typeCtrl = TextEditingController();
  StreamSubscription<Map<dynamic, dynamic>>? _sub;

  VoiceCapability? _capability;
  bool _checking = true;
  bool _listening = false;
  bool _showTypeBox = false;
  bool _committing = false;
  String _locale = AppFlavor.defaultVoiceLocale;
  String _partial = '';
  String? _statusMsg;
  static const _audio = native.MethodChannel('hiw/home_widget');
  Future<void> _silence() async {
    try { await _audio.invokeMethod<bool>('silence'); } catch (_) {}
  }
  Future<void> _readSummary(String text) async {
    try {
      if (await _audio.invokeMethod<bool>('read', text) == true) return;
    } catch (_) {}
    if (mounted) setState(() => _statusMsg = 'Install an offline English voice in Android text-to-speech settings.');
  }
  bool _starting = false;
  bool _settingsNeeded = false;
  final _levels = List<double>.filled(9, 0);
  double _rms = 0.0;
  int _elapsedSec = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _sub = _bridge.events.listen(_onVoiceEvent);
    if (widget.initialText != null && widget.initialText!.trim().isNotEmpty) {
      _draftCtrl.ingestTranscript(widget.initialText!.trim());
      _checking = false;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _startMic(); });
    }
  }

  @override
  void dispose() {
    _silence();
    _timer?.cancel();
    _sub?.cancel();
    _bridge.cancelListening();
    _typeCtrl.dispose();
    _draftCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkAndOptionallyStart() async {
    setState(() {
      _checking = true;
      _statusMsg = 'Checking offline English speech…';
    });
    final cap = await _bridge.checkCapability(locale: _locale);
    if (!mounted) return;
    setState(() {
      _capability = cap;
      _checking = false;
      _statusMsg = cap.userMessage;
      if (!cap.canListenOffline) _showTypeBox = true;
    });
  }

  void _onVoiceEvent(Map<dynamic, dynamic> e) {
    if (!mounted) return;
    switch (e['type']) {
      case 'started':
        _timer?.cancel();
        _elapsedSec = 0;
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted && _listening) setState(() => _elapsedSec++);
        });
        setState(() {
          _listening = true;
          _partial = '';
          _statusMsg = 'Listening ($_locale, offline)…';
        });
        break;
      case 'rms':
        final lvl = (e['level'] as num?)?.toDouble() ?? 0.0;
        if (_listening) {
          setState(() {
            _rms = lvl.clamp(0.0, 1.0);
            _levels.setRange(0, 8, _levels, 1);
            _levels.last = _rms;
          });
        }
        break;
      case 'partial':
        setState(() => _partial = (e['text'] as String?) ?? '');
        break;
      case 'final':
        _timer?.cancel();
        final text = ((e['text'] as String?) ?? '').trim();
        setState(() {
          _listening = false;
          _partial = '';
          _rms = 0.0;
        });
        if (text.isNotEmpty) {
          _draftCtrl.ingestTranscript(text);
          setState(() => _statusMsg = 'Heard: "$text"');
        }
        break;
      case 'error':
        _timer?.cancel();
        setState(() {
          _listening = false;
          _rms = 0.0;
          _statusMsg = (e['message'] as String?) ?? 'Voice unavailable.';
          _showTypeBox = true;
        });
        break;
      case 'stopped':
        _timer?.cancel();
        setState(() {
          _listening = false;
          _rms = 0.0;
        });
        break;
    }
  }

  Future<void> _startMic() async {
    if (_starting || _listening || _committing) return;
    setState(() {
      _starting = true;
      _checking = true;
      _settingsNeeded = false;
      _levels.fillRange(0, _levels.length, 0);
      _statusMsg = 'Preparing microphone…';
    });
    try {
      await _silence();
      if (!mounted) return;
      final permission = await Permission.microphone.request();
      if (!mounted) return;
      if (!permission.isGranted) {
        _settingsNeeded = permission.isPermanentlyDenied;
        _statusMsg = 'Allow microphone access to record, or type your meal.';
        _showTypeBox = true;
        return;
      }
      final cap = await _bridge.checkCapability(locale: _locale)
          .timeout(const Duration(seconds: 5));
      if (!mounted) return;
      _capability = cap;
      if (!cap.canListenOffline) {
        _statusMsg = cap.userMessage;
        _showTypeBox = true;
        return;
      }
      _showTypeBox = false;
      _statusMsg = 'Starting offline recognition…';
      if (!await _bridge.startListening(locale: cap.activeLocale)) {
        _statusMsg = 'Could not start recording. Retry or type your meal.';
        _showTypeBox = true;
      }
    } catch (_) {
      _statusMsg = 'Microphone unavailable. Check permissions or type your meal.';
      _showTypeBox = true;
    } finally {
      if (mounted) {
        setState(() {
          _starting = false;
          _checking = false;
        });
      }
    }
  }

  void _parseTyped() {
    final txt = _typeCtrl.text.trim();
    if (txt.isEmpty) return;
    _draftCtrl.ingestTranscript(txt);
    _typeCtrl.clear();
    setState(() {
      _showTypeBox = false;
      _statusMsg = 'Draft updated (${_draftCtrl.lastParseLatencyMs} ms)';
    });
  }

  Future<void> _confirmDraft() async {
    final d = _draftCtrl.draft;
    if (d == null || d.isEmpty || _committing) return;
    if (d.hasUnmatched) {
      setState(() {
        _statusMsg = 'Please fix or remove unmatched items before saving.';
      });
      return;
    }
    setState(() => _committing = true);

    try {
      final store = LocalLogStore();
      // Persistent stable opId created with the draft so retries/double-taps never duplicate.
      final opId =
          d.opId.isNotEmpty ? d.opId : LocalLogStore.newOpId('bundle');
      final res = await store.commitBundle(
        opId: opId,
        localDate: d.localDateKey,
        mealType: d.mealType.name,
        source: widget.source,
        items: d.foods.map((f) => f.toDbItem()).toList(),
        waterMl: d.totalWaterMl,
      );

      final savedNotes = <String>[];
      if (d.foods.isNotEmpty) savedNotes.add('${res.totalCalories} kcal');
      if (d.totalWaterMl > 0) savedNotes.add('${d.totalWaterMl} ml water');

      if (res.applied) {
        await LocalSyncBridge.markOpSynced(opId);
        if (d.totalWaterMl > 0) {
          await LocalSyncBridge.markOpSynced('$opId#water');
        }
        // Apply LOCKED original golden weekly AvatarLogic (3.2 H, 3.85 E base + Dinner/20:30 bonus).
        if (d.foods.isNotEmpty) {
          try {
            final mealIdx = switch (d.mealType) {
              MealType.breakfast => 0,
              MealType.lunch => 1,
              MealType.snack => 2,
              MealType.dinner || MealType.lateNight => 3,
            };
            final targetKcal = NutritionStore().dailyTargetCalories > 0
                ? NutritionStore().dailyTargetCalories
                : 2000;
            final delta = AvatarLogic.calculateHealthEnergy(
              mealQuality: d.mealType == MealType.lateNight
                  ? FoodQuality.junk
                  : FoodQuality.healthy,
              totalDailyCalories: NutritionStore().totalCalories + res.totalCalories,
              targetCalories: targetKcal,
              weeklyJunkCount: AvatarStore().weeklyJunkCount,
              mealIndex: mealIdx,
              currentTime: DateTime.now(),
            );
            AvatarStore().applyHealthEnergy(
              healthDelta: delta.healthDelta,
              energyBase: delta.energyBase,
              energyBonus: delta.energyBonus,
              isBonusEligible: delta.isBonusEligible,
              junkConsumed: delta.junkConsumed,
            );
          } catch (_) {}
          await ProgressionEngine().awardXP(
            20,
            title: 'Voice meal log',
            category: 'meal',
          );
        }
        // Apply LOCKED 60-minute hourly Water -> Stamina rule (max 16/day).
        if (d.totalWaterMl > 0) {
          final rewarded = await WaterStore().recordExternalRewardTick();
          if (rewarded) {
            try {
              AvatarStore().addStaminaFromWater();
            } catch (_) {}
            await ProgressionEngine().awardXP(
              10,
              title: 'Hydrated (+1 Glass)',
              category: 'water',
            );
          }
        }

        // Sync today's foods into legacy Hive-backed stores so existing tabs stay aligned.
        if (d.dateLabel == 'Today') {
          for (final f in d.foods) {
            final item = FoodItem(
              name: f.name,
              mealType: d.mealType,
              calories: f.calories,
              protein: f.protein,
              carbs: f.carbs,
              fats: f.fats,
              fiber: f.fiber,
              time: DateTime.now(),
            );
            NutritionStore().addFood(item);
            HistoryStore().addFood(item);
            try {
              HealthEngine().applyFood(item);
            } catch (_) {}
          }
        }
      }

      widget.onSaved?.call();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(true);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            res.alreadyApplied
                ? 'Already saved (duplicate prevented)'
                : 'Saved • ${savedNotes.join(' • ')}',
          ),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () async {
              final undone = await store.undoOperation(opId);
              if (undone.undone) {
                try {
                  AvatarStore().addStats(
                    h: -undone.reversedHealthDelta,
                    e: -undone.reversedEnergyDelta,
                    s: -undone.reversedStaminaDelta,
                  );
                } catch (_) {}
                if (undone.reversedXpDelta > 0) {
                  await ProgressionEngine().reverseXP(undone.reversedXpDelta);
                }
                widget.onSaved?.call();
              }
            },
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _committing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = HiwTheme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final reducedMotion = MediaQuery.of(context).disableAnimations;

    return ListenableBuilder(
      listenable: _draftCtrl,
      builder: (context, _) {
        final draft = _draftCtrl.draft;
        return Container(
          margin: EdgeInsets.only(top: 60.h),
          padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 18.h + bottomInset),
          decoration: BoxDecoration(
            color: t.isMinimal ? Colors.white : const Color(0xFF12171E),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
            border: Border.all(color: t.cardStroke),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Icon(Icons.mic_rounded, color: t.accentColor, size: 22.sp),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        'Log by voice',
                        style: TextStyle(
                          color: t.inkColor,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    // English locale pill (en-IN / en-US only)
                    TextButton(
                      onPressed: _listening
                          ? null
                          : () {
                              setState(() {
                                _locale =
                                    _locale == 'en-IN' ? 'en-US' : 'en-IN';
                              });
                              _checkAndOptionallyStart();
                            },
                      child: Text(
                        _locale,
                        style: TextStyle(
                          color: t.accentColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.sp,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: t.mutedColor),
                      onPressed: () {
                        if (_listening) _bridge.cancelListening();
                        Navigator.of(context).pop(false);
                      },
                    ),
                  ],
                ),

                // Status / partial transcript
                if (_checking)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 18.w,
                          height: 18.w,
                          child: const CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 10.w),
                        Text('Checking offline English speech…',
                            style: TextStyle(color: t.mutedColor, fontSize: 13.sp)),
                      ],
                    ),
                  )
                else ...[
                  if (_statusMsg != null)
                    Text(
                      _listening
                          ? '${_elapsedSec}s • ${_partial.isEmpty ? _statusMsg! : _partial}'
                          : _statusMsg!,
                      style: TextStyle(
                        color: _listening ? t.inkColor : t.mutedColor,
                        fontSize: 13.sp,
                      ),
                    ),
                  if (_settingsNeeded)
                    TextButton(onPressed: openAppSettings, child: const Text('Open microphone settings')),
                  if (_listening)
                    Center(child: Container(
                      margin: const EdgeInsets.only(top: 10),
                      width: 80, height: 80,
                      decoration: BoxDecoration(shape: BoxShape.circle,
                          color: t.accentColor.withValues(alpha: 0.14)),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(9, (i) => AnimatedContainer(
                          duration: Duration(milliseconds: reducedMotion ? 0 : 85),
                          curve: Curves.easeOut,
                          margin: const EdgeInsets.symmetric(horizontal: 1.25),
                          width: 4,
                          height: 5 + (reducedMotion ? 0.35 : _levels[i]) * (44 - (i - 4).abs() * 6),
                          decoration: BoxDecoration(color: t.accentColor,
                              borderRadius: BorderRadius.circular(3)),
                        )),
                      ),
                    )),
                ],

                // Offline pack download action if missing
                if (!_checking &&
                    _capability?.unavailableReason == 'offline_pack_missing')
                  Padding(
                    padding: EdgeInsets.only(top: 10.h),
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final res = await _bridge.downloadEnglishPack(
                          locale: _locale,
                        );
                        if (!mounted) return;
                        setState(() => _statusMsg = res.message);
                      },
                      icon: const Icon(Icons.download_rounded),
                      label: Text('Download Offline $_locale Pack'),
                    ),
                  ),

                // Typed fallback or "Add more" box
                if (_showTypeBox) ...[
                  SizedBox(height: 12.h),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _typeCtrl,
                          autofocus: true,
                          style: TextStyle(color: t.inkColor, fontSize: 14.sp),
                          decoration: InputDecoration(
                            hintText: 'e.g. Rice with 25g chicken, 100g curd, banana',
                            hintStyle: TextStyle(color: t.mutedColor, fontSize: 13.sp),
                            filled: true,
                            fillColor: t.cardBackground,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14.r),
                              borderSide: BorderSide(color: t.cardStroke),
                            ),
                          ),
                          onSubmitted: (_) => _parseTyped(),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      ElevatedButton(
                        onPressed: _parseTyped,
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                ],

                // Parsed editable draft preview
                if (draft != null && !draft.isEmpty) ...[
                  if (!_listening && !_starting)
                    TextButton.icon(
                      onPressed: () => _readSummary(
                        draft.hasUnmatched ? 'Please check unmatched foods.' :
                        '${draft.totalCalories} calories, ${draft.totalProtein} grams of protein, ${draft.totalWaterMl} millilitres of water.'),
                      icon: const Icon(Icons.volume_up_rounded),
                      label: const Text('Read totals aloud'),
                    ),
                  SizedBox(height: 14.h),
                  Container(
                    padding: EdgeInsets.all(12.r),
                    decoration: BoxDecoration(
                      color: t.cardBackground,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: t.cardStroke),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${draft.dateLabel} (${draft.localDateKey}) • ${draft.mealType.name.toUpperCase()}',
                              style: TextStyle(
                                color: Colors.amber,
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${draft.totalCalories} kcal • ${draft.totalProtein}g P',
                              style: TextStyle(
                                color: t.accentColor,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8.h),
                        for (final f in draft.foods)
                          _foodLineRow(f, t),
                        for (final w in draft.waters)
                          _waterLineRow(w, t),
                      ],
                    ),
                  ),
                ],

                SizedBox(height: 16.h),

                // Control buttons
                Row(
                  children: [
                    if (_listening) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _bridge.cancelListening(),
                          child: const Text('Cancel'),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => _bridge.stopListening(),
                          icon: const Icon(Icons.stop_rounded),
                          label: const Text('Stop'),
                        ),
                      ),
                    ] else ...[
                      IconButton.outlined(
                        tooltip: 'Type instead',
                        onPressed: () =>
                            setState(() => _showTypeBox = !_showTypeBox),
                        icon: Icon(Icons.keyboard_rounded, color: t.inkColor),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _starting || _checking ? null : _startMic,
                          icon: const Icon(Icons.mic_rounded),
                          label: Text(
                            draft == null || draft.isEmpty
                                ? 'Speak'
                                : 'Add more',
                          ),
                        ),
                      ),
                      if (draft != null && !draft.isEmpty) ...[
                        SizedBox(width: 8.w),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: (_committing || draft.hasUnmatched)
                                ? null
                                : _confirmDraft,
                            icon: Icon(draft.hasUnmatched
                                ? Icons.edit_rounded
                                : Icons.check_rounded),
                            label: Text(_committing
                                ? 'Saving…'
                                : (draft.hasUnmatched ? 'Fix item' : 'Confirm')),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _foodLineRow(DraftFoodLine f, HiwTheme t) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  f.name,
                  style: TextStyle(
                    color: t.inkColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.sp,
                  ),
                ),
                Text(
                  f.unmatched
                      ? 'Unmatched — adjust or pick in Search'
                      : f.needsQuantity
                          ? 'How much? Est. ${f.weightG}g • ${f.calories} kcal'
                          : '${f.weightG}g • ${f.calories} kcal • ${f.protein}g P',
                  style: TextStyle(
                    color: (f.unmatched || f.needsQuantity)
                        ? Colors.amber
                        : t.mutedColor,
                    fontSize: 11.sp,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            iconSize: 18.sp,
            icon: Icon(Icons.remove_circle_outline, color: t.mutedColor),
            onPressed: () {
              final next = (f.weightG - 25).clamp(10, 5000);
              _draftCtrl.updateFoodWeight(f.id, next);
            },
          ),
          IconButton(
            iconSize: 18.sp,
            icon: Icon(Icons.add_circle_outline, color: t.accentColor),
            onPressed: () {
              _draftCtrl.updateFoodWeight(f.id, f.weightG + 25);
            },
          ),
          IconButton(
            iconSize: 18.sp,
            icon: const Icon(Icons.close_rounded, color: Colors.redAccent),
            onPressed: () => _draftCtrl.removeFood(f.id),
          ),
        ],
      ),
    );
  }

  Widget _waterLineRow(DraftWaterLine w, HiwTheme t) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        children: [
          Icon(Icons.water_drop_rounded, color: Colors.lightBlueAccent, size: 18.sp),
          SizedBox(width: 6.w),
          Expanded(
            child: Text(
              'Water • ${w.volumeMl} ml (hydration only)',
              style: TextStyle(
                color: t.inkColor,
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => _draftCtrl.updateWaterMl(w.id, w.volumeMl + 250),
            child: const Text('+250'),
          ),
          IconButton(
            iconSize: 18.sp,
            icon: const Icon(Icons.close_rounded, color: Colors.redAccent),
            onPressed: () => _draftCtrl.removeWater(w.id),
          ),
        ],
      ),
    );
  }
}
