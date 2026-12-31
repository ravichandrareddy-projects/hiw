import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // 🔑 SystemNavigator

// screens
import 'screens/chatbot_screen.dart';
import 'screens/food_screen.dart';
import 'screens/scanner_screen.dart';
import 'screens/history_screen.dart';
import 'screens/avatar_screen.dart';
import 'screens/tester_code_screen.dart';
import 'screens/onboarding/onboarding_flow.dart';
import 'auth/auth_welcome.dart';
// import 'screens/mood_support_screen.dart'; // 🚫 Disabled
import 'screens/update_log_screen.dart'; // 🆕
import 'screens/splash_screen.dart'; // 🆕 HIW brand splash
import 'package:shared_preferences/shared_preferences.dart'; // 🆕

// widgets

// widgets
import 'widgets/bottom_nav.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

// hive
import 'hive/hive_init.dart';

// stores
import 'core/nutrition_store.dart';
import 'avatar/avatar_store.dart';
import 'core/app_state.dart';
import 'config/app_flavor.dart';
import 'core/local_log_store.dart';
import 'core/history_store.dart';
import 'core/water_store.dart';
import 'core/auth_service.dart'; // ☁️ Supabase swap (no-op unconfigured)
import 'core/tester_gate.dart';
import 'services/analytics_service.dart'; // 📊 Firebase-ready stub
import 'core/food_addons_config.dart'; // 🆕

// services
import 'services/notification_service.dart';
import 'services/version_service.dart';
// import 'services/mood_check_scheduler.dart'; // 🚫 Disabled
import 'services/food_recognition_service.dart'; // 🆕 ScannedItem
import 'core/food_item.dart'; // 🆕 MealType
import 'widgets/premium_glass_card.dart'; // 🆕
// import 'widgets/mood_check_overlay.dart'; // 🚫 Disabled

// events manager
import 'events/event_manager.dart';
import 'core/theme_manager.dart';
import 'themes/hiw_theme.dart'; // 🆕
import 'core/food_nutrition_database.dart'; // 🆕 2.6k Food Nutrition Database
import 'services/aurora_shader_service.dart'; // 🌌 DayTrace Aurora Preload

final themeManager = ThemeManager(); // Singleton

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // ⚡ Start HIWApp immediately on Frame 0 so SplashScreen animates at once
  // while heavy init runs concurrently in the background (zero frozen wait).
  runApp(const HIWApp());
}

Future<void>? _bootInitFuture;

Future<void> _ensureBootInit() {
  return _bootInitFuture ??= _runBootInit();
}

Future<void> _runBootInit() async {
  // Hive must open before NutritionStore; all other services init in parallel.
  final hiveChain = () async {
    try {
      await LocalLogStore().syncNativeFlavor();
      await initHive();
      NutritionStore(); // force restore calories BEFORE MainShell builds
      // Non-destructive one-time legacy Hive -> SQLite migration (unknown macros kept null).
      unawaited(_migrateLegacyToSqlite());
    } catch (_) {}
    try {
      await FoodNutritionDatabase().init();
      // Low-end optimization: do NOT eagerly decompress 41 country .tsv.gz
      // tables at boot. Lazy disk FTS4 3.5M global index runs in background.
      unawaited(LocalLogStore().ensureGlobalIndex());
    } catch (_) {}
  }();

  await Future.wait([
    hiveChain,
    NotificationService().init().catchError((_) {}),
    VersionService.incrementVersion().catchError((_) => 0),
    AuroraShaderService.preload().catchError((_) {}),
    if (!AppFlavor.localOnly) ensureSupabaseAuth().catchError((_) {}),
    if (!AppFlavor.localOnly) AnalyticsService().init().catchError((_) {}),
  ]);
}

Future<void> _migrateLegacyToSqlite() async {
  try {
    final hist = HistoryStore().allEntries;
    final legacyMeals = <Map<String, dynamic>>[];
    for (var i = 0; i < hist.length; i++) {
      final f = hist[i].food;
      legacyMeals.add({
        'opId': 'legacy_hist_${i}_${f.time.millisecondsSinceEpoch}',
        'name': f.name,
        'calories': f.calories,
        'mealType': f.mealType.name,
        'localDate': LocalLogStore.todayKey(f.time),
        'loggedAtUtc': f.time.toUtc().toIso8601String(),
        // Unknown historical macros remain null — never invented as 0 (PRD §7).
      });
    }
    final legacyWaters = <Map<String, dynamic>>[];
    final ws = WaterStore();
    await ws.init();
    if (ws.waterTicks > 0) {
      legacyWaters.add({
        'opId': 'legacy_water_${LocalLogStore.todayKey()}',
        'localDate': LocalLogStore.todayKey(),
        'volumeMl': ws.waterTicks * 250,
      });
    }
    if (legacyMeals.isNotEmpty || legacyWaters.isNotEmpty) {
      await LocalLogStore().migrateLegacyRecords(
        meals: legacyMeals,
        waters: legacyWaters,
      );
    }
    // Sync personalized targets into SQLite widget snapshot.
    final ns = NutritionStore();
    await LocalLogStore().setTargets(
      targetKcal: ns.dailyTargetCalories > 0 ? ns.dailyTargetCalories : null,
      targetProteinG: ns.proteinTargetG > 0 ? ns.proteinTargetG : null,
      targetWaterMl: ns.hydrationTargetMl > 0 ? ns.hydrationTargetMl : null,
    );
  } catch (_) {}
}

class HIWApp extends StatelessWidget {
  const HIWApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeManager,
      builder: (context, _) {
        return ScreenUtilInit(
          designSize: const Size(393, 851),
          minTextAdapt: true,
          builder: (context, child) {
            return MaterialApp(
              title: AppFlavor.isTestFlavor
                  ? 'HIWT – Testing'
                  : 'HIW – Health Is Wealth',
              debugShowCheckedModeBanner: false,
              theme: themeManager.currentThemeData, // 🔥 Uses Overrides
              builder: (context, appChild) {
                // 🆕 REDUCE UI SCALE - Makes everything 15% smaller
                return MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(
                        0.85), // 🔥 Reduced from 1.0 to fix zoom
                  ),
                  child: appChild!,
                );
              },
              home: const AppGate(), // 🔥 SINGLE ENTRY
            );
          },
        );
      },
    );
  }
}

/// 🔐 FINAL APP GATE (NO DUPLICATION, NO CONFLICT)
class AppGate extends StatefulWidget {
  const AppGate({super.key});

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slideController;
  late final Animation<Offset> _slideAnim;

  Widget? _destination;
  bool _destinationReady = false;
  bool _introCompleted = false;
  bool _slideStarted = false;
  bool _splashRemoved = false;

  @override
  void initState() {
    super.initState();

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _splashRemoved = true);
        }
      });

    _slideAnim = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-1.2, 0),
    ).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeInOutCubic),
    );

    // Resolve the next screen in parallel with the intro.
    _refreshDestination();
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  void _onIntroDone() {
    if (_introCompleted || !mounted) return;
    setState(() => _introCompleted = true);
    _maybeStartSlide();
  }

  void _maybeStartSlide() {
    // IMPORTANT: only slide away once the intro animation has finished.
    // (Previously this skipped the !_introCompleted guard, so the splash
    // vanished as soon as the destination resolved — killing the animation.)
    if (_slideStarted || !_introCompleted || _destination == null) return;
    _slideStarted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _slideController.forward();
    });
  }

  Future<void> _refreshDestination() async {
    try {
      final screen = await _decide();
      if (!mounted) return;
      setState(() {
        _destination = screen;
        _destinationReady = true;
      });
      _maybeStartSlide();
    } catch (error, stack) {
      debugPrint('AppGate: destination resolve failed: $error');
      debugPrintStack(stackTrace: stack);
      if (!mounted) return;
      setState(() {
        _destination = AuthWelcome(onDone: _refreshDestination);
        _destinationReady = true;
      });
      _maybeStartSlide();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Destination built behind the intro so there is never a blank frame.
        if (_destinationReady && _destination != null)
          Positioned.fill(child: _destination!),

        // Intro screen — slides off to the left when finished.
        if (!_splashRemoved)
          SlideTransition(
            position: _slideAnim,
            child: SplashScreen(
              key: const ValueKey('hiw-splash'),
              onDone: _onIntroDone,
            ),
          ),

        // Solid black until the first frame is ready.
        if (!_destinationReady && _splashRemoved)
          const ColoredBox(color: Colors.black),
      ],
    );
  }

  Future<Widget> _decide() async {
    await _ensureBootInit();
    // 1️⃣ Tester-verified check — HIW-T ONLY. Production HIW has NO activation gate.
    if (AppFlavor.isTestFlavor) {
      final verified = await AppState.isTesterVerified();
      if (!verified) {
        return TesterCodeScreen(
          onVerified: _refreshDestination,
        );
      }
    }

    // 2️⃣ Mandatory login (no skip) — Supabase plugs in at the end.
    final loggedIn = await AppState.isLoggedIn();
    if (!loggedIn) {
      return AuthWelcome(
        onDone: _refreshDestination,
      );
    }

    // 3️⃣ First-time personalization (skipped forever once done)
    final onboarded = await AppState.onboardingV1Done();
    if (!onboarded) {
      return OnboardingFlow(
        onDone: _refreshDestination,
      );
    }

    // 3️⃣ Fully ready user
    return const MainShell();
  }
}

/// ===============================
/// MAIN APP SHELL (UNCHANGED LOGIC)
/// ===============================
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 1;
  MealType? _scannerMealOverride;
  bool _showUpdateLogPrompt = false;

  // -------------------------
  // STORES
  // -------------------------
  final AvatarStore _avatarStore = AvatarStore();

  double avatarHealth = 0;
  double avatarEnergy = 0;
  double avatarStamina = 0;

  // -------------------------
  // FOOD SCAN STATE
  // -------------------------
  ImageProvider? scannedFoodImage;
  String? detectedFoodLabel;
  double scannedHealthyScore = 0;
  double scannedQuantity = 1.0;
  FoodNutritionRecord? scannedNutritionRecord;
  List<ScannedItem> scannedItems = const [];

  @override
  void initState() {
    super.initState();
    _initAvatar();
    // _initMoodScheduler(); // 🚫 Mood check disabled
    _checkUpdateLogPrompt(); // 🆕 Check if we should prompt for update log
  }

  Future<void> _checkUpdateLogPrompt() async {
    // Tester-only prompt (public release never sees it — audit §4).
    if (!(await TesterGate.isTesterMode())) return;
    final prefs = await SharedPreferences.getInstance();
    // Use a versioned key so we can prompt again for major updates if needed
    final hasSeen = prefs.getBool('has_seen_update_log_prompt_v3') ?? false;

    if (!hasSeen && mounted) {
      setState(() {
        _showUpdateLogPrompt = true;
      });
    }
  }

  Future<void> _markUpdateLogPromptSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_update_log_prompt_v3', true);
    if (mounted) {
      setState(() {
        _showUpdateLogPrompt = false;
      });
    }
  }

  Future<void> _initAvatar() async {
    await _avatarStore.init();
    final avatar = _avatarStore.avatar;

    // 🔔 FORCE PERMISSION PROMPT ON BOOT
    await NotificationService().requestPermissions();

    setState(() {
      avatarHealth = avatar.health;
      avatarEnergy = avatar.energy;
      avatarStamina = _avatarStore.dailyStaminaPreview;
    });
  }

  // 🆕 Initialize mood check scheduler (DISABLED)
  /*
  void _initMoodScheduler() {
    MoodCheckScheduler().init(() {
      if (mounted) {
        _showMoodCheckOverlay();
      }
    });

    Future.delayed(const Duration(seconds: 2), () async {
      if (!mounted) return;
      final shouldShow = await MoodCheckScheduler().shouldShowMoodCheck();
      if (shouldShow && mounted) {
        _showMoodCheckOverlay();
      }
    });
  }

  // 🆕 Show mood check overlay
  void _showMoodCheckOverlay() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => MoodCheckOverlay(
        onGood: () {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('😊 Great to hear you\'re doing well!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        },
        onNotGreat: () {
          Navigator.pop(context);
          if (mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const MoodSupportScreen(
                  initialMessage:
                      "I'm not doing so great today. Could use some support.",
                ),
              ),
            );
          }
        },
        onStruggling: () {
          Navigator.pop(context);
          if (mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const MoodSupportScreen(
                  initialMessage:
                      "I'm feeling really bad. I need help processing this.",
                ),
              ),
            );
          }
        },
        onDismiss: () {
          Navigator.pop(context);
        },
      ),
    );
  }
  */

  // -------------------------
  // SCANNER → FOOD
  // -------------------------
  void _onFoodAnalyzed({
    required ImageProvider image,
    required String label,
    required double healthyScore,
    double quantity = 1.0,
    FoodNutritionRecord? nutritionRecord,
    List<ScannedItem> items = const [],
  }) {
    // New shared result screen already saved directly — ignore ping.
    if (label == '__already_saved__') return;
    // 🔍 NORMALIZE LABEL (ML Output -> Internal Key)
    // 1. Lowercase
    // 2. Replace spaces with underscores
    String normalizedLabel = label.toLowerCase().replaceAll(' ', '_');

    // 🩹 MANUAL FIXES for misspellings or mismatches
    if (normalizedLabel == 'boild_egg') normalizedLabel = 'boiled_egg';
    if (normalizedLabel == 'noodils') normalizedLabel = 'noodles';
    if (normalizedLabel == 'mangopickle') normalizedLabel = 'mango_pickle';
    if (normalizedLabel == 'idly') normalizedLabel = 'idli';
    if (normalizedLabel == 'gulab jamun') normalizedLabel = 'gulab_jamun';

    // Debug print to help verify
    debugPrint('ML Label: $label -> Normalized: $normalizedLabel');

    setState(() {
      scannedFoodImage = image;
      detectedFoodLabel = normalizedLabel;
      scannedHealthyScore = healthyScore;
      scannedQuantity = quantity;
      scannedNutritionRecord = nutritionRecord;
      scannedItems = items;
      _currentIndex = 1;

      // 🚨 FORCE ADDONS SCREEN CHECK (only matters for legacy base-map foods;
      // foods from the nutrition database carry their own nutrition data)
      if (!foodAddons.containsKey(normalizedLabel) &&
          nutritionRecord == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Warning: No add-ons found for $label')),
        );
      }
    });
  }

  // -------------------------
  // FOOD → AVATAR
  // -------------------------
  void _updateAvatarFromFood({required int dailyRaw}) {
    _avatarStore.addDailyRaw(
      healthRaw: dailyRaw,
      energyRaw: dailyRaw,
      staminaRaw: 0,
    );

    final avatar = _avatarStore.avatar;

    setState(() {
      avatarHealth = avatar.health;
      avatarEnergy = avatar.energy;
      avatarStamina = _avatarStore.dailyStaminaPreview;

      // 🧹 CLEAR IMAGE BEFORE SWITCHING
      scannedFoodImage = null;
      detectedFoodLabel = null;
      scannedHealthyScore = 0;
      scannedQuantity = 1.0;
      scannedNutritionRecord = null;
      scannedItems = const [];

      // 🚀 SWITCH TO AVATAR TAB (Index 4)
      _currentIndex = 4;
    });
  }

  Widget _wrapWithEvent(Widget page) {
    return EventManager.wrapWithBackground(themeManager.currentThemeName, page);
  }

  @override
  Widget build(BuildContext context) {
    // ⚠️ Pages are built inline inside IndexedStack so Flutter keeps them alive.
    // ScannerScreen gets isActive so camera only runs on tab 2.
    final pages = <Widget>[
      _wrapWithEvent(Padding(
          padding: EdgeInsets.only(top: 48.h), child: const ChatbotScreen())),
      _wrapWithEvent(Padding(
          padding: EdgeInsets.only(top: 48.h),
          child: FoodScreen(
            onUpdateAvatar: _updateAvatarFromFood,
            scannedImage: scannedFoodImage,
            detectedLabel: detectedFoodLabel,
            healthyScore: scannedHealthyScore,
            quantity: scannedQuantity,
            nutritionRecord: scannedNutritionRecord,
            items: scannedItems,
            onOpenScanner: (meal) {
              setState(() {
                _scannerMealOverride = meal;
                _currentIndex = 2; // Switch to camera/scanner tab
              });
            },
          ))),
      _wrapWithEvent(ScannerScreen(
        onFoodAnalyzed: _onFoodAnalyzed,
        isActive: _currentIndex == 2,
        initialMeal: _scannerMealOverride,
      )),
      _wrapWithEvent(Padding(
          padding: EdgeInsets.only(top: 48.h), child: const HistoryScreen())),
      // 🌌 Living Avatar: full-screen immersive tab (no top padding, paused
      // whenever another tab is showing so Filament costs no GPU/battery).
      _wrapWithEvent(AvatarScreen(
        healthPercent: avatarHealth,
        energyPercent: avatarEnergy,
        staminaPercent: avatarStamina,
        isActive: _currentIndex == 4,
      )),
    ];

    return ListenableBuilder(
      listenable: themeManager,
      builder: (context, _) {
        final hiw = HiwTheme.of(context);
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop) return;
            if (_showUpdateLogPrompt) {
              await _markUpdateLogPromptSeen();
              return;
            }
            if (_currentIndex != 1) {
              setState(() => _currentIndex = 1);
              return;
            }
            // If on main tab, exit the app cleanly without crashes
            await SystemNavigator.pop();
          },
          child: Scaffold(
            extendBody: true, // 📏 ALLOWS BODY TO EXTEND BEHIND BOTTOM NAV
            backgroundColor: Colors.transparent,
            body: Stack(
              children: [
                Positioned.fill(
                  child: IndexedStack(
                    index: _currentIndex,
                    children: pages,
                  ),
                ),

                // 🧊 PREMIUM "HIW" HEADER (hidden on scanner + avatar tabs —
                // the camera / 3D stage have their own chrome there)
                if (_currentIndex != 2 && _currentIndex != 4)
                  SafeArea(
                    child: Align(
                      alignment: Alignment.topCenter,
                    child: Container(
                      margin: EdgeInsets.only(top: 8.h),
                      padding:
                          EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20.r),
                        color: hiw.isMinimal
                            ? Colors.white.withValues(alpha: 0.95)
                            : (themeManager.cardColorOverride ??
                                    Colors.white)
                                .withValues(alpha: 0.12),
                        border: Border.all(
                          color: Theme.of(context)
                              .primaryColor
                              .withValues(alpha: 0.35),
                          width: 0.8,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Theme.of(context)
                                .primaryColor
                                .withValues(alpha: 0.1),
                            blurRadius: 10.r,
                          ),
                        ],
                      ),
                      child: Text(
                        AppFlavor.displayName,
                        style: TextStyle(
                          fontSize: 12.sp,
                          letterSpacing: 3.w,
                          fontWeight: FontWeight.w900,
                          color: hiw.isMinimal
                              ? hiw.inkColor
                              : (themeManager.currentThemeName == 'christmas')
                                  ? Colors.white
                                  : Theme.of(context).primaryColor,
                        ),
                      ),
                    ),
                  ),
                ),

                // 🆕 ONE-TIME UPDATE LOG PROMPT OVERLAY
                if (_showUpdateLogPrompt)
                  Positioned.fill(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                      child: Container(
                        color: Colors.black.withValues(alpha: 0.4),
                        padding: EdgeInsets.symmetric(horizontal: 40.w),
                        child: Center(
                          child: PremiumGlassCard(
                            padding: EdgeInsets.all(24.r),
                            borderRadius: 24.r,
                              child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.rocket_launch_rounded,
                                    color: Theme.of(context).primaryColor,
                                    size: 48.sp),
                                SizedBox(height: 16.h),
                                Text(
                                  'New Updates Ready! 🚀',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: hiw.inkColor,
                                    fontSize: 18.sp,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5.w,
                                  ),
                                ),
                                SizedBox(height: 12.h),
                                Text(
                                  'Please give 5 minutes of your valuable time to see the new update logs and tester toolkit.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: hiw.mutedColor,
                                    fontSize: 13.sp,
                                    height: 1.5,
                                  ),
                                ),
                                SizedBox(height: 24.h),

                                // Action Buttons
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Theme.of(context)
                                          .primaryColor
                                          .withValues(alpha: 0.2),
                                      foregroundColor: Theme.of(context)
                                          .primaryColor,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12.r)),
                                      side: BorderSide(
                                          color: Theme.of(context)
                                              .primaryColor,
                                          width: 0.5),
                                    ),
                                    onPressed: () {
                                      _markUpdateLogPromptSeen();
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                const UpdateLogScreen()),
                                      );
                                    },
                                    child: const Text('Check Logs',
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold)),
                                  ),
                                ),
                                SizedBox(height: 8.h),
                                TextButton(
                                  onPressed: _markUpdateLogPromptSeen,
                                  child: Text(
                                    'Got it, maybe later',
                                    style: TextStyle(
                                        color: hiw.mutedColor,
                                        fontSize: 12.sp),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            bottomNavigationBar: BottomNav(
              currentIndex: _currentIndex,
              onTap: (i) {
                setState(() => _currentIndex = i);
              },
            ),
          ),
        );
      },
    );
  }
}
