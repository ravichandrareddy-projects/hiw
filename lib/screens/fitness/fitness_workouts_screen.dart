// lib/screens/fitness/fitness_workouts_screen.dart
// F2 · Workouts — Start workout, log completed activity, saved routines,
// activity categories, and recent sessions with Repeat / Edit / Delete (PRD §2).
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/fitness/fitness_store.dart';
import 'fitness_sheets.dart';
import 'fitness_ui.dart';

class FitnessWorkoutsScreen extends StatelessWidget {
  const FitnessWorkoutsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = FitnessStore();
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final active = store.activeWorkout;
        final routines = store.routines;
        final sessions = store.sessions;

        return ListView(
          padding: EdgeInsets.fromLTRB(14.w, 4.h, 14.w, 24.h),
          children: [
            // Start / Resume Workout hero
            FitnessCard(
              borderColor: FitnessPalette.lime.withValues(alpha: 0.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        active != null
                            ? Icons.play_circle_filled_rounded
                            : Icons.flash_on_rounded,
                        color: FitnessPalette.lime,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          active != null
                              ? 'In Progress: ${active.title}'
                              : 'Start a Workout',
                          style: TextStyle(
                            color: FitnessPalette.text,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    active != null
                        ? 'Your live timer & sets persist even if you switch tabs or leave Fitness.'
                        : 'Track live cardio or strength sets with a built-in rest timer — or log a completed session.',
                    style: TextStyle(
                      color: FitnessPalette.muted,
                      fontSize: 11.5.sp,
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: FitnessPalette.lime,
                            foregroundColor: const Color(0xFF04140B),
                            padding: EdgeInsets.symmetric(vertical: 11.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                          icon: Icon(
                            active != null
                                ? Icons.open_in_new_rounded
                                : Icons.play_arrow_rounded,
                            size: 18,
                          ),
                          label: Text(
                            active != null ? 'Resume' : 'Start Live',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          onPressed: () async {
                            if (active == null) {
                              await store.startActiveWorkout(
                                type: FitnessActivityType.strength,
                                title: 'Strength Session',
                                seedSets: const [
                                  StrengthSet(reps: 10),
                                  StrengthSet(reps: 10),
                                  StrengthSet(reps: 10),
                                ],
                              );
                            }
                            if (context.mounted) {
                              showActiveWorkoutSheet(context);
                            }
                          },
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: FitnessPalette.text,
                            side: const BorderSide(color: FitnessPalette.border),
                            padding: EdgeInsets.symmetric(vertical: 11.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                          icon: const Icon(Icons.edit_note_rounded, size: 18),
                          label: const Text('Log Past'),
                          onPressed: () => showLogActivitySheet(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 14.h),

            // Category quick-start grid
            Text(
              'ACTIVITIES',
              style: TextStyle(
                color: FitnessPalette.muted,
                fontSize: 10.sp,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
              ),
            ),
            SizedBox(height: 8.h),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 4,
              crossAxisSpacing: 8.w,
              mainAxisSpacing: 8.h,
              childAspectRatio: 0.98,
              children: FitnessActivityType.values.map((t) {
                final col = FitnessPalette.colorFor(t);
                return FitnessCard(
                  padding: EdgeInsets.all(6.r),
                  radius: 14,
                  borderColor: col.withValues(alpha: 0.25),
                  onTap: () => showLogActivitySheet(context, initialType: t),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(FitnessPalette.iconFor(t), color: col, size: 22.r),
                      SizedBox(height: 4.h),
                      Text(
                        t.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: FitnessPalette.text,
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            SizedBox(height: 16.h),

            // Saved routines
            Row(
              children: [
                Text(
                  'SAVED ROUTINES',
                  style: TextStyle(
                    color: FitnessPalette.muted,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                  ),
                ),
                const Spacer(),
                Text(
                  '${routines.length}',
                  style: TextStyle(
                    color: FitnessPalette.cyan,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.h),
            if (routines.isEmpty)
              FitnessCard(
                child: Text(
                  'No saved routines yet. Start a workout and tap "Save as reusable routine", or save any recent session below.',
                  style: TextStyle(color: FitnessPalette.muted, fontSize: 11.5.sp),
                ),
              )
            else
              for (final r in routines)
                Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: FitnessCard(
                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                    child: Row(
                      children: [
                        Icon(FitnessPalette.iconFor(r.type),
                            color: FitnessPalette.colorFor(r.type)),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.name,
                                  style: TextStyle(
                                      color: FitnessPalette.text,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.sp)),
                              Text(
                                [
                                  '${r.defaultDurationMin} min',
                                  if (r.defaultDistanceKm != null)
                                    '${r.defaultDistanceKm} km',
                                  if (r.defaultSets.isNotEmpty)
                                    '${r.defaultSets.length} sets',
                                ].join(' • '),
                                style: TextStyle(
                                    color: FitnessPalette.muted,
                                    fontSize: 10.5.sp),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.play_arrow_rounded,
                              color: FitnessPalette.lime),
                          tooltip: 'Start routine',
                          onPressed: () async {
                            await store.startActiveWorkout(
                              type: r.type,
                              title: r.name,
                              distanceKm: r.defaultDistanceKm,
                              seedSets: r.defaultSets,
                            );
                            if (context.mounted) {
                              showActiveWorkoutSheet(context);
                            }
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.white38, size: 18),
                          onPressed: () => store.deleteRoutine(r.id),
                        ),
                      ],
                    ),
                  ),
                ),
            SizedBox(height: 14.h),

            // Recent sessions
            Text(
              'RECENT SESSIONS',
              style: TextStyle(
                color: FitnessPalette.muted,
                fontSize: 10.sp,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
              ),
            ),
            SizedBox(height: 6.h),
            if (sessions.isEmpty)
              FitnessCard(
                child: Text(
                  'No workouts recorded yet. Tap "Start Live" or "Log Past" above.',
                  style: TextStyle(color: FitnessPalette.muted, fontSize: 11.5.sp),
                ),
              )
            else
              for (final s in sessions.take(25))
                Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: FitnessCard(
                    padding: EdgeInsets.all(12.r),
                    onTap: () => showLogActivitySheet(context, editing: s),
                    child: Row(
                      children: [
                        Container(
                          width: 38.r,
                          height: 38.r,
                          decoration: BoxDecoration(
                            color: FitnessPalette.colorFor(s.type)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(11.r),
                          ),
                          child: Icon(FitnessPalette.iconFor(s.type),
                              color: FitnessPalette.colorFor(s.type),
                              size: 20.r),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.title,
                                style: TextStyle(
                                  color: FitnessPalette.text,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5.sp,
                                ),
                              ),
                              Text(
                                [
                                  '${s.durationMin} min',
                                  if (s.distanceKm != null)
                                    '${s.distanceKm!.toStringAsFixed(1)} km',
                                  if (s.sets.isNotEmpty)
                                    '${s.sets.length} sets (${s.totalReps} reps)',
                                  if (s.estimatedKcal != null)
                                    '~${s.estimatedKcal} kcal est.',
                                ].join(' • '),
                                style: TextStyle(
                                  color: FitnessPalette.muted,
                                  fontSize: 10.5.sp,
                                ),
                              ),
                              Text(
                                '${fmtShortDate(s.startedAt)} • ${fmtClock(s.startedAt)} • ${s.source}',
                                style: TextStyle(
                                  color: FitnessPalette.muted
                                      .withValues(alpha: 0.72),
                                  fontSize: 9.5.sp,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert,
                              color: FitnessPalette.muted, size: 18),
                          color: FitnessPalette.cardAlt,
                          onSelected: (v) async {
                            if (v == 'repeat') {
                              await store.startActiveWorkout(
                                type: s.type,
                                title: s.title,
                                distanceKm: s.distanceKm,
                                seedSets: s.sets,
                              );
                              if (context.mounted) {
                                showActiveWorkoutSheet(context);
                              }
                            } else if (v == 'routine') {
                              await store.saveRoutine(WorkoutRoutine(
                                id: FitnessStore.newId('rt'),
                                name: s.title,
                                type: s.type,
                                defaultDurationMin: s.durationMin,
                                defaultDistanceKm: s.distanceKm,
                                defaultSets: s.sets,
                              ));
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content:
                                          Text('Saved "${s.title}" routine')),
                                );
                              }
                            } else if (v == 'delete') {
                              await store.deleteSession(s.id);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                                value: 'repeat', child: Text('Repeat workout')),
                            PopupMenuItem(
                                value: 'routine',
                                child: Text('Save as routine')),
                            PopupMenuItem(
                                value: 'delete', child: Text('Delete')),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}
