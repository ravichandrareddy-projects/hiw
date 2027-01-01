// lib/screens/fitness/fitness_today_screen.dart
// F1 · Today — Date, activity summary, log activity button, one recent workout,
// and last night's sleep summary (PRD §2).
// Never invents sensor values; missing data reads "No entry" or "Connect device".
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/fitness/fitness_store.dart';
import 'fitness_sheets.dart';
import 'fitness_ui.dart';

class FitnessTodayScreen extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;
  const FitnessTodayScreen({super.key, required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final store = FitnessStore();
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final today = store.summaryForDate(FitnessStore.todayKey());
        final latestWorkout = store.latestSession;
        final latestSleep = store.latestSleep;
        final pendingSleep = store.pendingSleep;
        final lastSaved = store.lastSavedAt;

        return ListView(
          padding: EdgeInsets.fromLTRB(14.w, 4.h, 14.w, 24.h),
          children: [
            // Date & data-source row
            Row(
              children: [
                Text(
                  'Today • ${fmtShortDate(DateTime.now())}',
                  style: TextStyle(
                    color: FitnessPalette.text,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Text(
                  lastSaved == null
                      ? 'No sync yet'
                      : 'Saved ${fmtClock(lastSaved)}',
                  style: TextStyle(
                    color: FitnessPalette.muted,
                    fontSize: 10.5.sp,
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),

            // Primary activity summary (2x2 clean grid, zero fake zeros!)
            FitnessCard(
              borderColor: FitnessPalette.cyan.withValues(alpha: 0.35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'ACTIVITY SUMMARY',
                        style: TextStyle(
                          color: FitnessPalette.cyan,
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'Intake kept separate',
                        style: TextStyle(
                          color: FitnessPalette.muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  Row(
                    children: [
                      Expanded(
                        child: _metricTile(
                          icon: Icons.directions_walk_rounded,
                          color: FitnessPalette.mint,
                          label: 'Steps',
                          value: today.steps != null
                              ? '${today.steps}'
                              : 'No entry',
                          sub: today.steps != null
                              ? 'Manual today'
                              : 'Connect device or log',
                          onTap: () => showLogActivitySheet(context,
                              initialType: FitnessActivityType.walking),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: _metricTile(
                          icon: Icons.timer_rounded,
                          color: FitnessPalette.lime,
                          label: 'Active Minutes',
                          value: today.activeMinutes > 0
                              ? '${today.activeMinutes} min'
                              : 'No entry',
                          sub: '${today.workoutCount} logged today',
                          onTap: () => onNavigateTab(1),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  Row(
                    children: [
                      Expanded(
                        child: _metricTile(
                          icon: Icons.route_rounded,
                          color: FitnessPalette.cyan,
                          label: 'Distance',
                          value: today.distanceKm != null
                              ? '${today.distanceKm!.toStringAsFixed(1)} km'
                              : 'No entry',
                          sub: 'Optional cardio input',
                          onTap: () => onNavigateTab(3),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: _metricTile(
                          icon: Icons.local_fire_department_rounded,
                          color: FitnessPalette.amber,
                          label: 'Est. Active Energy',
                          value: today.estimatedActiveKcal != null
                              ? '~${today.estimatedActiveKcal} kcal'
                              : 'No entry',
                          sub: 'Estimate from duration',
                          onTap: () => onNavigateTab(3),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),

            // Primary Log Activity CTA (supports sentence parser + manual)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: FitnessPalette.lime,
                  foregroundColor: const Color(0xFF04140B),
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18.r),
                  ),
                ),
                icon: const Icon(Icons.add_circle_outline_rounded),
                label: Text(
                  'Log Activity  (type or pick)',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                onPressed: () => showLogActivitySheet(context),
              ),
            ),
            SizedBox(height: 12.h),

            // One recent workout card
            FitnessCard(
              onTap: () => onNavigateTab(1),
              child: Row(
                children: [
                  Container(
                    width: 44.r,
                    height: 44.r,
                    decoration: BoxDecoration(
                      color: (latestWorkout != null
                              ? FitnessPalette.colorFor(latestWorkout.type)
                              : FitnessPalette.muted)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: Icon(
                      latestWorkout != null
                          ? FitnessPalette.iconFor(latestWorkout.type)
                          : Icons.fitness_center_rounded,
                      color: latestWorkout != null
                          ? FitnessPalette.colorFor(latestWorkout.type)
                          : FitnessPalette.muted,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'RECENT WORKOUT',
                          style: TextStyle(
                            color: FitnessPalette.muted,
                            fontSize: 9.5.sp,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          latestWorkout != null
                              ? latestWorkout.title
                              : 'No entry yet',
                          style: TextStyle(
                            color: FitnessPalette.text,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          latestWorkout != null
                              ? [
                                  '${latestWorkout.durationMin} min',
                                  if (latestWorkout.distanceKm != null)
                                    '${latestWorkout.distanceKm!.toStringAsFixed(1)} km',
                                  if (latestWorkout.sets.isNotEmpty)
                                    '${latestWorkout.sets.length} sets',
                                  fmtShortDate(latestWorkout.startedAt),
                                ].join(' • ')
                              : 'Tap to start a live workout or log one',
                          style: TextStyle(
                            color: FitnessPalette.muted,
                            fontSize: 11.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      color: FitnessPalette.muted),
                ],
              ),
            ),
            SizedBox(height: 10.h),

            // Last night's sleep summary
            FitnessCard(
              borderColor: FitnessPalette.sleep.withValues(alpha: 0.4),
              onTap: () => onNavigateTab(2),
              child: Row(
                children: [
                  Container(
                    width: 44.r,
                    height: 44.r,
                    decoration: BoxDecoration(
                      color: FitnessPalette.sleep.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: const Icon(Icons.bedtime_rounded,
                        color: FitnessPalette.sleep),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pendingSleep != null
                              ? 'BEDTIME IN PROGRESS'
                              : "LAST NIGHT'S SLEEP",
                          style: TextStyle(
                            color: FitnessPalette.sleep,
                            fontSize: 9.5.sp,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          pendingSleep != null
                              ? 'Started ${fmtClock(pendingSleep.startTime)}'
                              : (latestSleep != null
                                  ? latestSleep.formattedDuration
                                  : 'No entry yet'),
                          style: TextStyle(
                            color: FitnessPalette.text,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          pendingSleep != null
                              ? 'Tap to wake up & review'
                              : (latestSleep != null
                                  ? '${fmtClock(latestSleep.startTime)} → ${fmtClock(latestSleep.endTime)} • ${latestSleep.source == 'device' ? 'Device estimate' : 'Self-reported'}'
                                  : 'Tap Start bedtime without a watch'),
                          style: TextStyle(
                            color: FitnessPalette.muted,
                            fontSize: 11.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      color: FitnessPalette.muted),
                ],
              ),
            ),
            SizedBox(height: 10.h),

            // Honest connected devices placeholder (Health Connect arrives in P7)
            FitnessCard(
              child: Row(
                children: [
                  const Icon(Icons.watch_outlined,
                      color: FitnessPalette.cyan),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Connected Devices',
                          style: TextStyle(
                            color: FitnessPalette.text,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.sp,
                          ),
                        ),
                        Text(
                          'Manual logging is active offline. Read-only Health Connect sync (Samsung Health, Oura, Garmin) comes next.',
                          style: TextStyle(
                            color: FitnessPalette.muted,
                            fontSize: 10.5.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _metricTile({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
    required String sub,
    required VoidCallback onTap,
  }) {
    final isEmpty = value == 'No entry';
    return InkWell(
      borderRadius: BorderRadius.circular(14.r),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(10.r),
        decoration: BoxDecoration(
          color: FitnessPalette.cardAlt,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: color.withValues(alpha: isEmpty ? 0.16 : 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 16.r),
                SizedBox(width: 5.w),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: FitnessPalette.muted,
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 5.h),
            Text(
              value,
              style: TextStyle(
                color: isEmpty ? FitnessPalette.muted : FitnessPalette.text,
                fontSize: 15.sp,
                fontWeight: FontWeight.w900,
              ),
            ),
            SizedBox(height: 1.h),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: FitnessPalette.muted.withValues(alpha: 0.78),
                fontSize: 9.5.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
