// lib/screens/fitness/fitness_shell_screen.dart
// Full-screen Fitness area (PRD §1–§2):
// - Separate route with its own 4-tab bottom navigation: Today | Workouts | Sleep | Progress.
// - Main Nutrition bottom bar is hidden while inside.
// - Back returns to the exact same Nutrition position while preserving active workout & pending sleep.
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/fitness/fitness_store.dart';
import 'fitness_progress_screen.dart';
import 'fitness_sheets.dart';
import 'fitness_sleep_screen.dart';
import 'fitness_today_screen.dart';
import 'fitness_ui.dart';
import 'fitness_workouts_screen.dart';

class FitnessShellScreen extends StatefulWidget {
  final int initialTab;
  const FitnessShellScreen({super.key, this.initialTab = 0});

  @override
  State<FitnessShellScreen> createState() => _FitnessShellScreenState();
}

class _FitnessShellScreenState extends State<FitnessShellScreen> {
  final _store = FitnessStore();
  late int _tab;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, 3);
    _store.ensureLoaded();
  }

  void _switchTab(int i) => setState(() => _tab = i.clamp(0, 3));

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      backgroundColor: FitnessPalette.bgBottom,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [FitnessPalette.bgTop, FitnessPalette.bgBottom],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Clean persistent header
              Padding(
                padding: EdgeInsets.fromLTRB(12.w, 6.h, 14.w, 6.h),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: FitnessPalette.text),
                      tooltip: 'Back to Nutrition',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'HIW Fitness',
                          style: TextStyle(
                            color: FitnessPalette.text,
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.2,
                          ),
                        ),
                        Text(
                          _tabSubtitle(_tab),
                          style: TextStyle(
                            color: FitnessPalette.muted,
                            fontSize: 10.5.sp,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    const SourcePill(label: 'Manual · Offline'),
                  ],
                ),
              ),
              // Live active workout banner across all 4 Fitness tabs
              ListenableBuilder(
                listenable: _store,
                builder: (context, _) {
                  final active = _store.activeWorkout;
                  if (active == null) return const SizedBox.shrink();
                  return Padding(
                    padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 8.h),
                    child: FitnessCard(
                      padding: EdgeInsets.symmetric(
                          horizontal: 12.w, vertical: 8.h),
                      borderColor: FitnessPalette.lime.withValues(alpha: 0.55),
                      onTap: () => showActiveWorkoutSheet(context),
                      child: Row(
                        children: [
                          Icon(FitnessPalette.iconFor(active.type),
                              color: FitnessPalette.lime, size: 18.r),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              'Active: ${active.title} • ${active.isPaused ? "Paused" : "Tap to resume"}',
                              style: TextStyle(
                                color: FitnessPalette.text,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Icon(Icons.open_in_new_rounded,
                              color: FitnessPalette.lime, size: 16),
                        ],
                      ),
                    ),
                  );
                },
              ),
              // Independent 4-tab body state
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: [
                    FitnessTodayScreen(onNavigateTab: _switchTab),
                    const FitnessWorkoutsScreen(),
                    const FitnessSleepScreen(),
                    const FitnessProgressScreen(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(
            14.w, 4.h, 14.w, (bottomInset > 0 ? bottomInset : 10.h)),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xF20A191F),
            borderRadius: BorderRadius.circular(32.r),
            border: Border.all(
              color: FitnessPalette.cyan.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 6.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _navItem(0, Icons.today_rounded, 'Today'),
                _navItem(1, Icons.fitness_center_rounded, 'Workouts'),
                _navItem(2, Icons.bedtime_rounded, 'Sleep'),
                _navItem(3, Icons.show_chart_rounded, 'Progress'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _tabSubtitle(int t) {
    switch (t) {
      case 0:
        return 'Daily overview & quick log';
      case 1:
        return 'Live sessions, routines & history';
      case 2:
        return 'Bedtime tracker & weekly timeline';
      default:
        return 'Weight trend, frequency & records';
    }
  }

  Widget _navItem(int idx, IconData icon, String label) {
    final active = _tab == idx;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _switchTab(idx),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 7.h, horizontal: 6.w),
          decoration: active
              ? BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [FitnessPalette.cyan, FitnessPalette.lime],
                  ),
                  borderRadius: BorderRadius.circular(24.r),
                )
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 20.r,
                color: active
                    ? const Color(0xFF04140B)
                    : FitnessPalette.muted,
              ),
              SizedBox(height: 2.h),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: active
                      ? const Color(0xFF04140B)
                      : FitnessPalette.muted,
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
