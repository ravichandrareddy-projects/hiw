// lib/screens/fitness/fitness_sleep_screen.dart
// F3 · Sleep — Start bedtime / wake up review, last session, weekly timeline,
// manual entry, naps, and bedtime window schedule (PRD §2, §4 S1–S2).
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/fitness/fitness_store.dart';
import 'fitness_sheets.dart';
import 'fitness_ui.dart';

class FitnessSleepScreen extends StatelessWidget {
  const FitnessSleepScreen({super.key});

  String _fmtTimeOfDay(int h, int m) {
    final hh = h % 12 == 0 ? 12 : h % 12;
    final mm = m.toString().padLeft(2, '0');
    final ap = h >= 12 ? 'PM' : 'AM';
    return '$hh:$mm $ap';
  }

  @override
  Widget build(BuildContext context) {
    final store = FitnessStore();
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final pending = store.pendingSleep;
        final latest = store.latestSleep;
        final settings = store.bedtimeSettings;
        final sessions = store.sleepSessions;

        // Build exact 7-day timeline using wakeDate attribution (no fake fills)
        final now = DateTime.now();
        final days = List.generate(7, (i) {
          final d = now.subtract(Duration(days: 6 - i));
          final k = FitnessStore.dateKey(d);
          final mins = sessions
              .where((s) => s.wakeDate == k && !s.isNap)
              .fold<int>(0, (sum, s) => sum + s.durationMinutes);
          return (date: d, key: k, minutes: mins);
        });

        return ListView(
          padding: EdgeInsets.fromLTRB(14.w, 4.h, 14.w, 24.h),
          children: [
            // Hero Bedtime / Wake Up control card
            FitnessCard(
              borderColor: FitnessPalette.sleep.withValues(alpha: 0.55),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.bedtime_rounded,
                          color: FitnessPalette.sleep),
                      SizedBox(width: 8.w),
                      Text(
                        pending != null
                            ? 'Sleep In Progress'
                            : 'Sleep Without a Watch',
                        style: TextStyle(
                          color: FitnessPalette.text,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    pending != null
                        ? 'Started ${fmtShortDate(pending.startTime)} at ${fmtClock(pending.startTime)} '
                            '(${pending.elapsedMinutes ~/ 60}h ${pending.elapsedMinutes % 60}m ago). '
                            'Tap Wake up to review start & end times.'
                        : 'Tap Start bedtime when going to sleep. Survives app close & reboot. '
                            'You always confirm wake-up times before saving.',
                    style: TextStyle(
                      color: FitnessPalette.muted,
                      fontSize: 11.5.sp,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  if (pending != null)
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: FitnessPalette.coral,
                              side: const BorderSide(
                                  color: FitnessPalette.coral),
                              padding: EdgeInsets.symmetric(vertical: 11.h),
                            ),
                            onPressed: () => store.discardPendingSleep(),
                            child: const Text('Discard'),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: FitnessPalette.sleep,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: 11.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                            icon: const Icon(Icons.wb_sunny_rounded, size: 18),
                            label: const Text('Wake up & Review',
                                style: TextStyle(fontWeight: FontWeight.w800)),
                            onPressed: () => showSleepReviewSheet(
                              context,
                              fromPending: pending,
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: FitnessPalette.sleep,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: 11.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                            icon: const Icon(Icons.nights_stay_rounded,
                                size: 18),
                            label: const Text('Start Bedtime',
                                style: TextStyle(fontWeight: FontWeight.w800)),
                            onPressed: () => store.startBedtime(),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: FitnessPalette.text,
                              side: const BorderSide(
                                  color: FitnessPalette.border),
                              padding: EdgeInsets.symmetric(vertical: 11.h),
                            ),
                            onPressed: () => showSleepReviewSheet(
                              context,
                              isNapDefault: true,
                            ),
                            child: const Text('+ Nap'),
                          ),
                        ),
                      ],
                    ),
                  SizedBox(height: 6.h),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => showSleepReviewSheet(context),
                      icon: const Icon(Icons.edit_calendar_outlined, size: 15),
                      label: const Text('Enter sleep manually'),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),

            // Last session summary
            if (latest != null) ...[
              FitnessCard(
                onTap: () => showSleepReviewSheet(context, editing: latest),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          latest.isNap ? 'LAST NAP' : 'LAST NIGHT',
                          style: TextStyle(
                            color: FitnessPalette.sleep,
                            fontSize: 9.5.sp,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                          ),
                        ),
                        Text(
                          latest.formattedDuration,
                          style: TextStyle(
                            color: FitnessPalette.text,
                            fontSize: 22.sp,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '${fmtClock(latest.startTime)} → ${fmtClock(latest.endTime)} • Wake ${fmtShortDate(latest.endTime)}',
                          style: TextStyle(
                            color: FitnessPalette.muted,
                            fontSize: 10.5.sp,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    SourcePill(
                      label: latest.source == 'device'
                          ? 'Device'
                          : 'Self-reported',
                      icon: latest.source == 'device'
                          ? Icons.watch_rounded
                          : Icons.edit_rounded,
                      color: FitnessPalette.sleep,
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12.h),
            ],

            // 7-day weekly timeline (honest gaps!)
            FitnessCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'WEEKLY TIMELINE',
                        style: TextStyle(
                          color: FitnessPalette.muted,
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Time in bed • ${days.where((d) => d.minutes > 0).length}/7 nights',
                        style: TextStyle(
                          color: FitnessPalette.muted,
                          fontSize: 10.sp,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  SizedBox(
                    height: 92.h,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: days.map((d) {
                        final hours = d.minutes / 60.0;
                        final frac = (hours / 10.0).clamp(0.0, 1.0);
                        const dayLbls = [
                          'M', 'T', 'W', 'T', 'F', 'S', 'S'
                        ];
                        return Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                d.minutes > 0
                                    ? '${hours.toStringAsFixed(1)}h'
                                    : '—',
                                style: TextStyle(
                                  color: d.minutes > 0
                                      ? FitnessPalette.text
                                      : FitnessPalette.muted,
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Container(
                                width: 18.w,
                                height: d.minutes > 0
                                    ? (52.h * frac).clamp(8.h, 52.h)
                                    : 4.h,
                                decoration: BoxDecoration(
                                  color: d.minutes > 0
                                      ? FitnessPalette.sleep
                                      : Colors.white12,
                                  borderRadius: BorderRadius.circular(6.r),
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                dayLbls[d.date.weekday - 1],
                                style: TextStyle(
                                  color: FitnessPalette.muted,
                                  fontSize: 9.5.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),

            // Bedtime schedule settings (S1)
            FitnessCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'BEDTIME SCHEDULE',
                    style: TextStyle(
                      color: FitnessPalette.muted,
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Bedtime reminders',
                        style: TextStyle(
                            color: FitnessPalette.text, fontSize: 13.sp)),
                    subtitle: Text(
                      'Window: ${_fmtTimeOfDay(settings.bedtimeHour, settings.bedtimeMinute)} – '
                      '${_fmtTimeOfDay(settings.wakeHour, settings.wakeMinute)}',
                      style: TextStyle(
                          color: FitnessPalette.muted, fontSize: 11.sp),
                    ),
                    activeThumbColor: FitnessPalette.sleep,
                    value: settings.remindersEnabled,
                    onChanged: (v) => store.updateBedtimeSettings(
                        settings.copyWith(remindersEnabled: v)),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: FitnessPalette.text,
                            side:
                                const BorderSide(color: FitnessPalette.border),
                          ),
                          onPressed: () async {
                            final t = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay(
                                  hour: settings.bedtimeHour,
                                  minute: settings.bedtimeMinute),
                            );
                            if (t != null) {
                              store.updateBedtimeSettings(settings.copyWith(
                                  bedtimeHour: t.hour, bedtimeMinute: t.minute));
                            }
                          },
                          child: Text(
                              'Bed ${_fmtTimeOfDay(settings.bedtimeHour, settings.bedtimeMinute)}'),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: FitnessPalette.text,
                            side:
                                const BorderSide(color: FitnessPalette.border),
                          ),
                          onPressed: () async {
                            final t = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay(
                                  hour: settings.wakeHour,
                                  minute: settings.wakeMinute),
                            );
                            if (t != null) {
                              store.updateBedtimeSettings(settings.copyWith(
                                  wakeHour: t.hour, wakeMinute: t.minute));
                            }
                          },
                          child: Text(
                              'Wake ${_fmtTimeOfDay(settings.wakeHour, settings.wakeMinute)}'),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Shift-work schedule',
                        style: TextStyle(
                            color: FitnessPalette.text, fontSize: 13.sp)),
                    subtitle: Text(
                      'Never infers sleep from the clock alone',
                      style: TextStyle(
                          color: FitnessPalette.muted, fontSize: 10.5.sp),
                    ),
                    activeThumbColor: FitnessPalette.sleep,
                    value: settings.shiftWorkMode,
                    onChanged: (v) => store.updateBedtimeSettings(
                        settings.copyWith(shiftWorkMode: v)),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),

            // Recent sleep log history
            if (sessions.isNotEmpty) ...[
              Text(
                'HISTORY',
                style: TextStyle(
                  color: FitnessPalette.muted,
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                ),
              ),
              SizedBox(height: 6.h),
              for (final s in sessions.take(15))
                Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: FitnessCard(
                    padding:
                        EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                    onTap: () => showSleepReviewSheet(context, editing: s),
                    child: Row(
                      children: [
                        Icon(
                          s.isNap
                              ? Icons.airline_seat_recline_normal_rounded
                              : Icons.bedtime_rounded,
                          color: FitnessPalette.sleep,
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${s.formattedDuration}${s.isNap ? ' (Nap)' : ''}',
                                style: TextStyle(
                                  color: FitnessPalette.text,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.sp,
                                ),
                              ),
                              Text(
                                '${fmtShortDate(s.endTime)} • ${fmtClock(s.startTime)} → ${fmtClock(s.endTime)}'
                                '${s.interruptions > 0 ? ' • ${s.interruptions} wake' : ''}',
                                style: TextStyle(
                                  color: FitnessPalette.muted,
                                  fontSize: 10.5.sp,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.white38, size: 18),
                          onPressed: () => store.deleteSleep(s.id),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}
