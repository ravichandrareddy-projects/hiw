// lib/avatar/living/avatar_viewer.dart
// Real-time 3D viewport for the Living Avatar — Google Filament via
// Thermion Flutter (thermion_flutter 0.8.0 / Filament v1.81).
//
// Verified against the installed toolchain (see HIW_3D_Avatars notes):
//  • Flutter 3.50 ≥ Thermion's required 3.44, minSdk = flutter default ≥ 22.
//  • ViewerWidget loads bundled assets and `file://` cache files natively
//    (Thermion's Flutter asset loader handles both), plays named glTF
//    skeletal animations with crossfade, and exposes morph-target sets.
//  • Pause/resume uses ThermionFlutterPlugin.pauseFrameScheduler() so no
//    GPU work happens while the tab is hidden or the app is backgrounded.
//
// Lifestyle state → animation name candidates + morph weights happen here
// (AvatarAnimationManager role); customization/asset/progress stay in their
// own modules. When the GLB has no matching animation/morphs (e.g. the
// bundled test mannequin), the character simply stands in its authored
// pose — nothing crashes, and the placeholder underneath keeps the screen
// alive while the engine boots.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:thermion_flutter/thermion_flutter.dart';
import 'avatar_models.dart';
import 'avatar_placeholder.dart';
import 'avatar_stage.dart';
import '../avatar_store.dart';

class AvatarViewer extends StatefulWidget {
  /// Bundled asset path (`assets/avatars/male.glb`) or downloaded
  /// `file://…` URI resolved by AvatarAssetManager. Null → placeholder only.
  final String? assetUri;
  final AvatarCustomization customization;
  final LifestyleState state;
  final bool paused; // tab inactive or app backgrounded
  final bool closeUp;
  final bool spinning;
  final int resetNonce;
  final Color stageColor;
  final void Function(List<String> animationNames, String? playing)? onAnimationInfo;
  /// Pseudo-3D turn/zoom for the placeholder renderer (GLB mode uses the
  /// Thermion orbit camera instead).
  final double placeholderYaw;
  final double placeholderZoom;
  final VoidCallback? onEngineFailed;

  const AvatarViewer({
    super.key,
    required this.assetUri,
    required this.customization,
    required this.state,
    required this.paused,
    required this.closeUp,
    this.spinning = false,
    required this.resetNonce,
    required this.stageColor,
    this.onAnimationInfo,
    this.placeholderYaw = 0,
    this.placeholderZoom = 1,
    this.onEngineFailed,
  });

  @override
  State<AvatarViewer> createState() => AvatarViewerState();
}

class AvatarViewerState extends State<AvatarViewer> with SingleTickerProviderStateMixin {
  final _orbit = AvatarOrbit();
  late final Ticker _motion = createTicker(_tick);
  AvatarAppearance? _appearance;
  Duration _lastTick = Duration.zero;
  bool _updating = false;
  double _aspect = 1;
  String? _reaction;
  String? _faceGesture;
  Timer? _faceEnd;
  final _recent = <String>[];
  final _initialCamera = Vector3(0, .02, 3.2);

  void _wake() {
    if (!mounted || widget.paused || !_ready || _motion.isActive) return;
    _lastTick = Duration.zero;
    _motion.start();
  }

  void _tick(Duration now) async {
    final viewer = _viewer;
    if (_updating || viewer == null || widget.paused) return;
    final dt = ((now - _lastTick).inMicroseconds / 1e6).clamp(.001, .033);
    _lastTick = now;
    final moving = _orbit.advance(dt, widget.spinning);
    if (!moving) _motion.stop();
    _updating = true;
    try {
      await _orbit.position(viewer, _aspect, widget.customization.heightScale);
      if (mounted) await _appearance?.respond(moving ? _orbit.sway : 0);
    } catch (e) {
      if (mounted) debugPrint('Avatar orbit: $e');
    } finally {
      _updating = false;
    }
  }

  void _style() {
    _playback = _playback.then((_) async {
      if (mounted) await _appearance?.apply(widget.customization);
    }).catchError((Object error) { debugPrint('Avatar style: $error'); });
  }

  void _onReward() {
    if (!mounted || !_ready || widget.paused || _celebrating) return;
    final reaction = AvatarStore().takeReaction();
    if (reaction != null) unawaited(playCelebration(reaction));
  }
  ThermionViewer? _viewer;
  ThermionAsset? _asset;
  List<String> _animationNames = const [];
  List<MorphTargetSet> _morphSets = const [];
  String? _playing;
  String? _playingFace;
  FacialPerformance? _manualFace;
  bool _blinkWritePending = false;
  Future<void> _playback = Future<void>.value();
  Timer? _celebrationEnd;
  Timer? _idleTimer;
  String? _idleName;
  final _random = math.Random();
  final _faceClock = Stopwatch();
  double _faceDuration = 0;
  static final _keyLight = DirectLight.sun(direction: Vector3(.35, -.55, -1));
  bool _ready = false;
  bool _failed = false;
  Timer? _blinkTimer;
  Timer? _failTimer;
  bool _celebrating = false;

  bool get _lowQuality => widget.customization.quality == AvatarQuality.low;

  @override
  void initState() {
    super.initState();
    AvatarStore().addListener(_onReward);
    _watchLoad();
  }

  void _watchLoad() {
    _failTimer?.cancel();
    if (widget.paused || widget.assetUri == null || _ready) return;
    _failTimer = Timer(const Duration(seconds: 35), () {
      if (mounted && !_ready && !_failed) {
        setState(() => _failed = true);
        widget.onEngineFailed?.call();
      }
    });
  }

  @override
  void didUpdateWidget(AvatarViewer old) {
    super.didUpdateWidget(old);
    if (old.customization != widget.customization && _ready) {
      _style();
      _wake();
    }
    if (widget.paused) {
      _motion.stop();
    } else if (old.paused || widget.spinning != old.spinning) {
      _wake();
      _onReward();
    }
    if (old.state != widget.state || widget.paused) {
      _idleTimer?.cancel();
      if (old.state != widget.state) _idleName = null;
    }
    if (old.state != widget.state || old.customization.face != widget.customization.face || widget.paused) {
      _faceEnd?.cancel();
      _faceGesture = null;
    }
    if (old.paused != widget.paused) {
      if (widget.paused) {
        _faceClock.stop();
      } else if (_playingFace != null) {
        _faceClock.start();
      }
      _setSchedulerPaused(widget.paused);
      _watchLoad();
      if (widget.paused) _blinkTimer?.cancel();
    }
    if (old.state != widget.state || old.customization.face != widget.customization.face ||
        (old.paused && !widget.paused)) {
      _syncPlayback();
    }
    if (old.resetNonce != widget.resetNonce || old.closeUp != widget.closeUp) {
      unawaited(_resetCamera());
    }
    if (old.customization.quality != widget.customization.quality && _viewer != null) {
      unawaited(_updateBloom(_viewer!));
    }
  }

  @override
  void dispose() {
    AvatarStore().removeListener(_onReward);
    _motion.dispose();
    _faceEnd?.cancel();
    _idleTimer?.cancel();
    _blinkTimer?.cancel();
    _failTimer?.cancel();
    _celebrationEnd?.cancel();
    super.dispose();
  }

  void _setSchedulerPaused(bool paused) {
    try {
      if (paused) {
        ThermionFlutterPlugin.instance.pauseFrameScheduler();
      } else {
        ThermionFlutterPlugin.instance.resumeFrameScheduler();
      }
    } catch (_) {
      // Engine may not be initialised yet on first frames — harmless.
    }
  }

  Future<void> _resetCamera() async {
    _orbit.reset(widget.closeUp);
    _wake();
  }

  /// Celebration layer: plays a celebration clip once (if the GLB has one),
  /// then returns to the current lifestyle animation.
  Future<void> playCelebration([String reaction = 'Reaction_Celebration']) async {
    final asset = _asset;
    if (asset == null || _celebrating || _animationNames.isEmpty) return;
    final name = _animationNames.contains(reaction) ? reaction : _pickName(LifestyleState.celebrationCandidates);
    if (name == null) return;
    if (widget.paused) return;
    final seconds = await asset.getGltfAnimationDuration(_animationNames.indexOf(name));
    if (!mounted || asset != _asset || _celebrating || widget.paused) return;
    _celebrating = true;
    _reaction = name;
    _faceEnd?.cancel();
    _faceGesture = null;
    _idleTimer?.cancel();
    await _syncPlayback();
    if (!mounted || asset != _asset) return;
    _celebrationEnd = Timer(Duration(milliseconds: (seconds * 1000).ceil()), () {
      _celebrating = false;
      _reaction = null;
      _syncPlayback();
      _onReward();
    });
  }

  Future<void> _syncPlayback() {
    _playback = _playback.then((_) async {
      if (mounted && !widget.paused && _ready) await _applyState();
    }).catchError((Object error) { debugPrint('Avatar playback: $error'); });
    return _playback;
  }

  String? _pickName(List<String> candidates) {
    if (_animationNames.isEmpty) return null;
    final lower = _animationNames.map((n) => n.toLowerCase()).toList();
    for (final c in candidates) {
      final i = lower.indexOf(c.toLowerCase());
      if (i >= 0) return _animationNames[i];
    }
    for (final c in candidates) {
      final stem = c.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
      for (var i = 0; i < lower.length; i++) {
        if (lower[i].replaceAll(RegExp(r'[^a-z]'), '').contains(stem) ||
            stem.contains(lower[i].replaceAll(RegExp(r'[^a-z]'), ''))) {
          return _animationNames[i];
        }
      }
    }
    return null;
  }

  List<String> get _idleChoices {
    if (!_animationNames.contains('Idle_Settle') || _celebrating) return const [];
    if (_animationNames.contains('Idle_Neutral') && widget.state != LifestyleState.active) {
      return [
        'Idle_Neutral','Idle_Neutral','Idle_Breathing','Idle_Breathing',
        'Idle_WeightShift_Left','Idle_WeightShift_Right','Idle_Look_Left','Idle_Look_Right',
        'Idle_Look_Around','Idle_Head_Tilt','Idle_Hand_Adjustment','Idle_Finger_Movement',
        'Idle_Wrist_Adjustment','Idle_Shoulder_Relax','Idle_Neck_Stretch','Idle_Relaxed',
        if (widget.state == LifestyleState.highEnergy) 'Idle_Observe',
        if (widget.state == LifestyleState.lowEnergy || widget.state == LifestyleState.recovery)
          ...['Idle_Relaxed','Idle_Unwind'],
      ].where(_animationNames.contains).toList();
    }
    final choices = switch (widget.state) {
      LifestyleState.balanced => const ['Idle_Settle','Idle_Settle','Idle_Observe','Idle_Unwind'],
      LifestyleState.lowEnergy => const ['Idle_Unwind','Idle_Unwind','Idle_Settle','Low_Energy'],
      LifestyleState.recovery => const ['Idle_Unwind','Recovery','Idle_Settle'],
      LifestyleState.highEnergy => const ['Idle_Observe','High_Energy','Idle_Settle'],
      LifestyleState.active => const <String>[],
    };
    return choices.where(_animationNames.contains).toList();
  }

  Future<void> _scheduleIdle(ThermionAsset asset, String name) async {
    if (_idleTimer?.isActive == true || !_idleChoices.contains(name)) return;
    final seconds = await asset.getGltfAnimationDuration(_animationNames.indexOf(name));
    if (!mounted || asset != _asset || widget.paused || _celebrating || !_idleChoices.contains(name)) return;
    final hold = (seconds / widget.state.animationSpeed * (.88 + _random.nextDouble() * .20))
        .clamp(5.0, 36.0);
    _idleTimer = Timer(Duration(milliseconds: (1000 * hold).round()), () {
      if (!mounted || widget.paused || _celebrating || asset != _asset) return;
      _recent.add(name);
      if (_recent.length > 4) _recent.removeAt(0);
      final next = _idleChoices.where((clip) => !_recent.contains(clip)).toList();
      if (next.isEmpty) next.addAll(_idleChoices.where((clip) => clip != name));
      if (next.isEmpty) return;
      _idleName = next[_random.nextInt(next.length)];
      if (widget.state == LifestyleState.balanced &&
          widget.customization.face == AvatarFace.auto && _random.nextDouble() < .36) {
        const gestures = ['Idle_Smile', 'Idle_Blink', 'Idle_Double_Blink'];
        final gesture = gestures[_random.nextInt(gestures.length)];
        if (_animationNames.contains(gesture)) _faceGesture = gesture;
      }
      _syncPlayback();
    });
  }

  Future<void> _applyState() async {
    final asset = _asset;
    if (asset == null) return;
    final expr = AvatarExpression.of(widget.state);
    // --- skeletal animation by name present in this GLB ---
    final choices = _idleChoices;
    final name = _reaction ?? (choices.isNotEmpty
        ? (choices.contains(_idleName) ? _idleName : choices.first)
        : _pickName(widget.state.animationCandidates));
    final performance = widget.customization.face.performance(widget.state);
    final desiredFace = performance.clip;
    final upgraded = _celebrating && widget.customization.face == AvatarFace.auto
        ? 'Face_Smile' : widget.customization.face.v2Clip(widget.state);
    final face = _faceGesture ?? (_animationNames.contains(upgraded) ? upgraded :
        (_animationNames.contains(desiredFace) ? desiredFace : null));
    final resumeFace = face != null && face == _playingFace;
    final bodyChanged = name != null && name != _playing;
    final fadingBody = bodyChanged && _playing != null;
    if (_playingFace != null && (bodyChanged || _playingFace != face)) {
      await asset.stopGltfAnimation(_animationNames.indexOf(_playingFace!));
      _playingFace = null;
    }
    if (!mounted || asset != _asset) return;
    if (name != null && bodyChanged) {
        await asset.playGltfAnimation(
          _animationNames.indexOf(name),
          loop: !_celebrating,
          replaceActive: true,
          crossfade: 0.6,
          speed: _celebrating ? 1 : widget.state.animationSpeed,
        );
        _playing = name;
        widget.onAnimationInfo?.call(_animationNames, name);
    }
    if (!mounted || asset != _asset) return;
    if (name != null) await _scheduleIdle(asset, name);
    if (!mounted || asset != _asset || widget.paused) return;
    final manual = performance.morph != null && _morphSets.any((set) =>
        set.targets.any((t) => t.name == performance.morph));
    if (_manualFace != null && _manualFace != performance) {
      _blinkTimer?.cancel();
      await _writeManualFace(_manualFace!, 0, clear: true);
      _manualFace = null;
    }
    if (!mounted || asset != _asset) return;
    if (face != null) {
      _blinkTimer?.cancel();
      if (face != _playingFace) {
        // Thermion 0.8 clears the active body fade when another layer starts.
        if (fadingBody) await Future<void>.delayed(const Duration(milliseconds: 620));
        if (!mounted || asset != _asset || widget.paused) return;
        final slot = _animationNames.indexOf(face);
        final duration = await asset.getGltfAnimationDuration(slot);
        if (!mounted || asset != _asset || widget.paused) return;
        // The installed native animation manager accepts the start offset in seconds.
        final offset = resumeFace && _faceDuration > 0 ?
            (_faceClock.elapsedMicroseconds / Duration.microsecondsPerSecond) % _faceDuration : 0.0;
        await asset.playGltfAnimation(slot, loop: true, replaceActive: false,
            crossfade: 0, startOffset: offset);
        if (!mounted || asset != _asset) return;
        if (face == _faceGesture) {
          _faceEnd?.cancel();
          _faceEnd = Timer(Duration(milliseconds: (duration * 1000).round()), () {
            _faceGesture = null;
            _syncPlayback();
          });
        }
        if (!resumeFace) _faceClock.reset();
        _faceClock.start();
        _faceDuration = duration;
        _playingFace = face;
      }
      return;
    }
    if (manual) {
      if (_manualFace != performance || _blinkTimer?.isActive != true) {
        _manualFace = performance;
        await _writeManualFace(performance, 0, reset: true);
        if (mounted && !widget.paused && asset == _asset) _startManualBlink(performance);
      }
      return;
    }
    // Downloadable packs can provide named morphs without the HIW facial clips.
    for (final set in _morphSets) {
      final weights = <String, double>{};
      for (final target in set.targets) {
        final n = (target.name ?? '').toLowerCase();
        if (n.isEmpty || n.contains('blink')) continue;
        if (n.contains('smile') || n.contains('happy') || n.contains('grin')) {
          weights[target.name!] = expr.smile.clamp(0.0, 1.0);
        } else if (n.contains('sad') || n.contains('frown') || n.contains('frown')) {
          weights[target.name!] = math.max(
              (-expr.smile).clamp(0.0, 1.0), expr.tiredness * 0.7);
        } else if (n.contains('tired') ||
            n.contains('sleep') ||
            n.contains('droop') ||
            n.contains('eyelid')) {
          weights[target.name!] = expr.tiredness;
        } else if (n.contains('brow') && n.contains('raise')) {
          weights[target.name!] = (1 - expr.tiredness) * 0.6;
        } else if (n.contains('brow')) {
          weights[target.name!] = expr.tiredness * 0.6;
        }
      }
      if (weights.isNotEmpty) {
        try {
          await set.setWeights(weights);
        } catch (_) {}
      }
    }
    _armBlink();
  }

  Future<void> _writeManualFace(FacialPerformance face, double closed,
      {bool clear = false, bool reset = false}) async {
    final asset = _asset;
    for (final set in _morphSets) {
      if (!mounted || asset != _asset || asset == null || asset.isDestroyed) return;
      final lids = set.targets.any((t) => t.name == 'Eyes_Closed');
      final weights = <String, double>{};
      for (final target in set.targets) {
        final name = target.name;
        if (name == 'Eyes_Closed') {
          weights[name!] = closed;
        } else if (name != null && name == face.morph) {
          weights[name] = clear ? 0 : face.strength * (lids ? 1 - closed : 1);
        } else if (reset && name != null &&
            const {'Smile','Happy','Tired','Relaxed','Serious','Frustrated','Blink_Left','Blink_Right','Brow_Raise'}.contains(name)) {
          weights[name] = 0;
        }
      }
      if (weights.isNotEmpty) await set.setWeights(weights);
    }
  }

  void _startManualBlink(FacialPerformance face) {
    _blinkTimer?.cancel();
    final clock = Stopwatch()..start();
    var lastWeight = 0.0;
    _blinkTimer = Timer.periodic(const Duration(milliseconds: 20), (timer) {
      if (!mounted || widget.paused || _blinkWritePending) return;
      final frame = clock.elapsedMicroseconds * 24 ~/ Duration.microsecondsPerSecond;
      final weight = widget.customization.gender.blinkWeightAt(frame);
      if (weight == lastWeight) return;
      _blinkWritePending = true;
      _playback = _playback.then((_) async {
        if (!mounted || widget.paused || timer != _blinkTimer || face != _manualFace) return;
        await _writeManualFace(face, weight);
        lastWeight = weight;
      }).catchError((Object error) { debugPrint('Avatar blink: $error'); })
        .whenComplete(() => _blinkWritePending = false);
    });
  }

  void _armBlink() {
    _blinkTimer?.cancel();
    final hasBlink = _morphSets.any((s) => s.targets
        .any((t) => (t.name ?? '').toLowerCase().contains('blink')));
    if (!hasBlink) return;
    _blinkTimer = Timer.periodic(const Duration(milliseconds: 3400), (_) async {
      if (!mounted || widget.paused) return;
      for (final set in _morphSets) {
        for (final target in set.targets) {
          if ((target.name ?? '').toLowerCase().contains('blink')) {
            try {
              await set.setWeight(target.name!, 1.0);
            } catch (_) {}
          }
        }
      }
      await Future.delayed(const Duration(milliseconds: 140));
      if (!mounted) return;
      for (final set in _morphSets) {
        for (final target in set.targets) {
          if ((target.name ?? '').toLowerCase().contains('blink')) {
            try {
              await set.setWeight(target.name!, 0.0);
            } catch (_) {}
          }
        }
      }
    });
  }

  Future<void> _onAssetLoaded(ThermionViewer viewer, ThermionAsset asset) async {
    if (!mounted || widget.assetUri == null) return;
    _asset = asset;
    _viewer = viewer;
    try {
      await asset.transformToUnitCube();
    } catch (_) {}
    try {
      _animationNames = await asset.getGltfAnimationNames();
    } catch (_) {
      _animationNames = const [];
    }
    try {
      _morphSets = await asset.getMorphTargetSets();
    } catch (_) {
      _morphSets = const [];
    }
    if (!mounted || asset != _asset) return;
    setState(() {
      _ready = true;
      _failed = false;
    });
    _failTimer?.cancel();
    _setSchedulerPaused(widget.paused);
    if (_animationNames.contains('Idle_Neutral')) {
      final appearance = AvatarAppearance(asset);
      try {
        await appearance.bind(_morphSets);
        if (!mounted || asset != _asset) return;
        _appearance = appearance;
        _style();
      } catch (error) {
        debugPrint('Avatar material binding: $error');
      }
    }
    if (!mounted || asset != _asset) return;
    await _resetCamera();
    await _syncPlayback();
    _onReward();
  }

  Future<void> _updateBloom(ThermionViewer viewer) async {
    try {
      await viewer.setBloom(widget.customization.quality == AvatarQuality.high, 0.35);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final uri = widget.assetUri;
    if (uri == null) {
      return AvatarPlaceholderLive(
        customization: widget.customization,
        state: widget.state,
        paused: widget.paused,
        yaw: widget.placeholderYaw,
        zoom: widget.placeholderZoom,
        closeUp: widget.closeUp,
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        ViewerWidget(
          key: ValueKey(uri),
          assetPath: uri,
          transformToUnitCube: true,
          postProcessing: !_lowQuality,
          directLight: _keyLight,
          background: widget.stageColor,
          manipulatorType: ManipulatorType.NONE,
          initialCameraPosition: _initialCamera,
          initial: AvatarPlaceholderLive(
            customization: widget.customization,
            state: widget.state,
            paused: widget.paused,
            yaw: widget.placeholderYaw,
            zoom: widget.placeholderZoom,
            closeUp: widget.closeUp,
          ),
          onViewerAvailable: (viewer) async {
            _viewer = viewer;
            await _updateBloom(viewer);
          },
          onAssetLoaded: _onAssetLoaded,
        ),
        LayoutBuilder(builder: (context, box) {
          final aspect = box.maxWidth / math.max(box.maxHeight, 1.0);
          if (aspect > 0 && aspect != _aspect) {
            _aspect = aspect;
            WidgetsBinding.instance.addPostFrameCallback((_) => _wake());
          }
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: (_) => _orbit.begin(),
            onScaleUpdate: (d) {
              _orbit.drag(d);
              _wake();
            },
          );
        }),
        // soft contact shadow under the figure (studio ground feel)
        if (_ready && !widget.closeUp)
          Positioned.fill(
            child: IgnorePointer(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Container(
                    width: 170,
                    height: 26,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(40),
                      gradient: RadialGradient(colors: [
                        Colors.black.withValues(alpha: 0.32),
                        Colors.black.withValues(alpha: 0.0),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (_failed)
          Positioned(
            left: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.info_outline, size: 14, color: Colors.white70),
                  SizedBox(width: 6),
                  Text(
                    '3D engine couldn’t start here — showing live preview instead',
                    style: TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
