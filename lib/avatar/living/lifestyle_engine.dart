// lib/avatar/living/lifestyle_engine.dart
// HIW Lifestyle Engine — transparent, rule-based mapping from data HIW
// actually stores to an avatar lifestyle state + six wellness indicators.
//
// Rules (in priority order), all derived from the user's own logs:
//   1. User logged physical activity today (≥20 min)      → ACTIVE
//   2. User-reported recovery ≤ 2/5, or sleep < 5.5 h     → RECOVERY
//   3. Energy score ≥ 75                                  → HIGH ENERGY
//   4. Energy score < 35 (and some data logged today)     → LOW ENERGY
//   5. Otherwise                                          → BALANCED
// Energy score prefers the user's own 1–5 report, then AvatarStore energy.
// Indicators with no underlying HIW data report hasData=false instead of an
// invented number. This is illustrative wellness feedback about logging
// patterns — not a medical assessment, and body shape is never used.
import 'package:flutter/material.dart';
import 'avatar_models.dart';

class AvatarLifestyleEngine {
  const AvatarLifestyleEngine();

  static String _pct(double v01) => '${(v01.clamp(0.0, 1.0) * 100).round()}%';

  LifestyleResult compute(LifestyleInput i) {
    // ---- Energy ------------------------------------------------------------
    final double? energy01;
    final String energyValue, energyDetail, energySource;
    if (i.reportedEnergy != null) {
      energy01 = i.reportedEnergy! / 5.0;
      energyValue = '${i.reportedEnergy}/5 today';
      energyDetail =
          'You told HIW how energised you feel today. Quick-log it again below any time — your avatar style follows your own report first.';
      energySource = 'Your quick-log on this screen';
    } else if (i.hasAvatarHistory && i.avatarEnergy != null) {
      energy01 = (i.avatarEnergy! / 100).clamp(0.0, 1.0);
      energyValue = _pct(energy01);
      energyDetail =
          'HIW Avatar energy grows as you log balanced meals through the week. Log your meals in the Food tab to move it.';
      energySource = 'HIW Avatar energy (from your meal history)';
    } else {
      energy01 = null;
      energyValue = 'No data';
      energyDetail =
          'No energy signal yet. Log a meal, water, or use “How do you feel today?” below and your avatar will respond to real data.';
      energySource = 'Waiting for your first HIW logs';
    }

    // ---- Nutrition ---------------------------------------------------------
    final double? nutrition01;
    final String nutritionValue, nutritionDetail, nutritionSource;
    if (i.calorieTarget > 0) {
      nutrition01 = (i.caloriesToday / i.calorieTarget).clamp(0.0, 1.0);
      nutritionValue = '${i.caloriesToday} / ${i.calorieTarget} kcal';
      final p = i.proteinTargetG > 0
          ? ' Protein so far: ${i.proteinG.round()}g of ${i.proteinTargetG}g target.'
          : '';
      nutritionDetail =
          'Calories logged today against your HIW daily target.$p';
      nutritionSource = 'Food tab → today’s meals';
    } else if (i.caloriesToday > 0) {
      nutrition01 = null;
      nutritionValue = '${i.caloriesToday} kcal';
      nutritionDetail =
          'Calories logged today. Set a daily target in your profile to see progress as a percentage.';
      nutritionSource = 'Food tab → today’s meals';
    } else {
      nutrition01 = null;
      nutritionValue = 'No data';
      nutritionDetail =
          'Nothing logged today yet. Add a meal from the Food tab and this indicator comes alive.';
      nutritionSource = 'Food tab → today’s meals';
    }

    // ---- Hydration ---------------------------------------------------------
    final hydration01 = (i.waterTicks / 16).clamp(0.0, 1.0);
    final hydrationValue =
        i.waterTicks == 0 ? 'No data' : '${i.waterTicks}/16 glasses';
    final hydrationDetail = i.waterTicks == 0
        ? 'No water logged today yet. Tap water in the Food tab — each glass also nudges your HIW Avatar stamina.'
        : 'Water glasses logged today in HIW (16 glasses fill the ring).';

    // ---- Sleep -------------------------------------------------------------
    final double? sleep01;
    final String sleepValue, sleepDetail;
    if (i.sleepHours != null) {
      // Display scale only (9 h = full ring); the hour value itself is the data.
      sleep01 = (i.sleepHours! / 9).clamp(0.0, 1.0);
      sleepValue = '${i.sleepHours!.toStringAsFixed(1)} h';
      sleepDetail =
          'You logged this sleep yourself today. Under 5.5 h puts your avatar into a gentler Recovery style.';
    } else {
      sleep01 = null;
      sleepValue = 'Not logged';
      sleepDetail =
          'HIW doesn’t measure sleep automatically. Log last night’s sleep below and it will show here — nothing is estimated.';
    }

    // ---- Physical activity --------------------------------------------------
    final double? activity01;
    final String activityValue, activityDetail;
    if (i.activityMinutes != null) {
      activity01 = (i.activityMinutes! / 60).clamp(0.0, 1.0);
      activityValue = '${i.activityMinutes} min today';
      activityDetail = i.activityMinutes! >= 20
          ? 'You logged at least 20 active minutes today, so your avatar switches to the Active style (walking/stretching animation when your GLB provides one).'
          : 'Activity logged today. Reach 20 minutes and the avatar switches to the Active style.';
    } else {
      activity01 = null;
      activityValue = 'Not logged';
      activityDetail =
          'HIW has no step/workout sensor feed yet. Log today’s activity minutes below — your profile activity level is lifestyle context, not today’s movement, so it isn’t faked into a number here.';
    }

    // ---- Recovery ------------------------------------------------------------
    final double? recovery01;
    final String recoveryValue, recoveryDetail, recoverySource;
    if (i.reportedRecovery != null) {
      recovery01 = i.reportedRecovery! / 5.0;
      recoveryValue = '${i.reportedRecovery}/5 today';
      recoveryDetail =
          'You told HIW how recovered you feel today. 2/5 or below puts the avatar into its calm Recovery style.';
      recoverySource = 'Your quick-log on this screen';
    } else if (i.hasAvatarHistory && i.stamina != null) {
      recovery01 = (i.stamina! / 100).clamp(0.0, 1.0);
      recoveryValue = _pct(recovery01);
      recoveryDetail =
          'HIW Avatar stamina is linked to your water logging — it is a habit signal, not a measure of your body’s recovery.';
      recoverySource = 'HIW Avatar stamina (water-linked)';
    } else {
      recovery01 = null;
      recoveryValue = 'No data';
      recoveryDetail =
          'No recovery signal yet. Log water in the Food tab or tell HIW how recovered you feel below.';
      recoverySource = 'Waiting for your first HIW logs';
    }

    final indicators = <WellnessIndicator>[
      WellnessIndicator(
        id: 'energy',
        label: 'Energy',
        icon: Icons.bolt_rounded,
        value01: energy01,
        valueLabel: energyValue,
        detail: energyDetail,
        source: energySource,
        hasData: energy01 != null,
      ),
      WellnessIndicator(
        id: 'nutrition',
        label: 'Nutrition',
        icon: Icons.restaurant_rounded,
        value01: nutrition01,
        valueLabel: nutritionValue,
        detail: nutritionDetail,
        source: nutritionSource,
        hasData: i.caloriesToday > 0,
      ),
      WellnessIndicator(
        id: 'hydration',
        label: 'Hydration',
        icon: Icons.water_drop_rounded,
        value01: hydration01,
        valueLabel: hydrationValue,
        detail: hydrationDetail,
        source: 'Food tab → water counter',
        hasData: i.waterTicks > 0,
      ),
      WellnessIndicator(
        id: 'sleep',
        label: 'Sleep',
        icon: Icons.bedtime_rounded,
        value01: sleep01,
        valueLabel: sleepValue,
        detail: sleepDetail,
        source: i.sleepHours != null
            ? 'Your quick-log on this screen'
            : 'Not measured by HIW — log it below',
        hasData: i.sleepHours != null,
      ),
      WellnessIndicator(
        id: 'activity',
        label: 'Activity',
        icon: Icons.directions_run_rounded,
        value01: activity01,
        valueLabel: activityValue,
        detail: activityDetail,
        source: i.activityMinutes != null
            ? 'Your quick-log on this screen'
            : 'Not measured by HIW — log it below',
        hasData: i.activityMinutes != null,
      ),
      WellnessIndicator(
        id: 'recovery',
        label: 'Recovery',
        icon: Icons.healing_rounded,
        value01: recovery01,
        valueLabel: recoveryValue,
        detail: recoveryDetail,
        source: recoverySource,
        hasData: recovery01 != null,
      ),
    ];

    // ---- State ---------------------------------------------------------------
    final LifestyleState state;
    if (i.activityMinutes != null && i.activityMinutes! >= 20) {
      state = LifestyleState.active;
    } else if ((i.reportedRecovery != null && i.reportedRecovery! <= 2) ||
        (i.sleepHours != null && i.sleepHours! < 5.5)) {
      state = LifestyleState.recovery;
    } else if (energy01 != null && energy01 >= 0.75) {
      state = LifestyleState.highEnergy;
    } else if (energy01 != null && energy01 < 0.35 && i.hasAvatarHistory) {
      state = LifestyleState.lowEnergy;
    } else {
      state = LifestyleState.balanced;
    }

    final summary = switch (state) {
      LifestyleState.highEnergy =>
        'Confident & bright — your HIW logs are in a strong place today.',
      LifestyleState.lowEnergy =>
        'A gentler pace today. Small steady logs (water, a meal) help you feel it.',
      LifestyleState.balanced =>
        i.hasAvatarHistory
            ? 'Relaxed & steady — your avatar is following your HIW logs.'
            : 'Log food, water or today’s check-in and your avatar will follow.',
      LifestyleState.active =>
        'You logged activity today — energised, moving style.',
      LifestyleState.recovery =>
        'Resting style — your avatar is keeping things calm today.',
    };

    return LifestyleResult(
      state: state,
      indicators: indicators,
      summaryLine: summary,
    );
  }
}
