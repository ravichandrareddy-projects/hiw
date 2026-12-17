// lib/avatar/living/avatar_detail_sheets.dart
// Bottom sheets for the six wellness indicators (with honest quick-logs for
// sleep / activity / felt energy & recovery — the only values HIW cannot
// measure itself) and for the avatar progress timeline.
import 'package:flutter/material.dart';
import 'avatar_models.dart';
import 'avatar_progress_service.dart';

/// Detail sheet for one indicator. [input] supplies raw numbers for the
/// nutrition/hydration readouts; [quickLog] is the current user log;
/// [onQuickSave] persists new user-reported values.
Future<void> showIndicatorDetailSheet(
  BuildContext context, {
  required WellnessIndicator indicator,
  required LifestyleInput input,
  required AvatarQuickLog quickLog,
  required ValueChanged<AvatarQuickLog> onQuickSave,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _IndicatorDetailSheet(
      indicator: indicator,
      input: input,
      quickLog: quickLog,
      onQuickSave: onQuickSave,
    ),
  );
}

class _IndicatorDetailSheet extends StatefulWidget {
  final WellnessIndicator indicator;
  final LifestyleInput input;
  final AvatarQuickLog quickLog;
  final ValueChanged<AvatarQuickLog> onQuickSave;
  const _IndicatorDetailSheet({
    required this.indicator,
    required this.input,
    required this.quickLog,
    required this.onQuickSave,
  });

  @override
  State<_IndicatorDetailSheet> createState() => _IndicatorDetailSheetState();
}

class _IndicatorDetailSheetState extends State<_IndicatorDetailSheet> {
  late double _sleep = widget.quickLog.sleepHours ?? 7.0;
  late int _activity = widget.quickLog.activityMinutes ?? 0;
  int? _energy;
  int? _recovery;

  @override
  void initState() {
    super.initState();
    _energy = widget.quickLog.reportedEnergy;
    _recovery = widget.quickLog.reportedRecovery;
  }

  Widget _feelPicker(String label, int? value, ValueChanged<int> pick) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Row(
          children: List.generate(5, (i) {
            final v = i + 1;
            final sel = value == v;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: ChoiceChip(
                  label: Text('$v',
                      style: TextStyle(
                          fontWeight:
                              sel ? FontWeight.w800 : FontWeight.w500)),
                  selected: sel,
                  onSelected: (_) => pick(v),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 4),
        Text('1 = very low · 5 = great', style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ind = widget.indicator;
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: accent.withValues(alpha: 0.14),
                  child: Icon(ind.icon, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ind.label,
                          style: theme.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      Text(ind.valueLabel,
                          style: TextStyle(
                              color: accent, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (ind.value01 != null)
              LinearProgressIndicator(
                value: ind.value01,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),
            const SizedBox(height: 12),
            Text(ind.detail),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.source_outlined, size: 14),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('Source: ${ind.source}',
                      style: theme.textTheme.bodySmall),
                ),
              ],
            ),
            if (ind.id == 'nutrition') ...[
              const SizedBox(height: 16),
              Text(
                'Today: ${widget.input.caloriesToday} kcal'
                '${widget.input.calorieTarget > 0 ? ' of ${widget.input.calorieTarget} kcal target' : ''}'
                ' · Protein ${widget.input.proteinG.round()}g'
                '${widget.input.proteinTargetG > 0 ? ' of ${widget.input.proteinTargetG}g' : ''}',
              ),
            ],
            if (ind.id == 'hydration') ...[
              const SizedBox(height: 16),
              Text('Water glasses today: ${widget.input.waterTicks} / 16 — log more from the Food tab water counter.'),
            ],
            if (ind.id == 'energy' || ind.id == 'recovery') ...[
              const SizedBox(height: 20),
              _feelPicker(
                ind.id == 'energy'
                    ? 'How is your energy today?'
                    : 'How recovered do you feel today?',
                ind.id == 'energy' ? _energy : _recovery,
                (v) => setState(() {
                  if (ind.id == 'energy') {
                    _energy = v;
                  } else {
                    _recovery = v;
                  }
                }),
              ),
            ],
            if (ind.id == 'sleep') ...[
              const SizedBox(height: 20),
              Text('Last night’s sleep: ${_sleep.toStringAsFixed(1)} h',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Slider(
                value: _sleep,
                min: 0,
                max: 12,
                divisions: 24,
                label: '${_sleep.toStringAsFixed(1)} h',
                onChanged: (v) => setState(() => _sleep = v),
              ),
            ],
            if (ind.id == 'activity') ...[
              const SizedBox(height: 20),
              Text('Active minutes today: $_activity',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Slider(
                value: _activity.toDouble(),
                min: 0,
                max: 120,
                divisions: 24,
                label: '$_activity min',
                onChanged: (v) => setState(() => _activity = v.round()),
              ),
              Wrap(
                spacing: 8,
                children: [10, 20, 30, 45, 60].map((m) {
                  return ActionChip(
                    label: Text('$m min'),
                    onPressed: () => setState(() => _activity = m),
                  );
                }).toList(),
              ),
            ],
            if (ind.id == 'energy' ||
                ind.id == 'recovery' ||
                ind.id == 'sleep' ||
                ind.id == 'activity') ...[
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Save today’s log'),
                  onPressed: () {
                    widget.onQuickSave(AvatarQuickLog(
                      date: widget.quickLog.date,
                      sleepHours: ind.id == 'sleep'
                          ? _sleep
                          : widget.quickLog.sleepHours,
                      activityMinutes: ind.id == 'activity'
                          ? _activity
                          : widget.quickLog.activityMinutes,
                      reportedEnergy:
                          _energy ?? widget.quickLog.reportedEnergy,
                      reportedRecovery:
                          _recovery ?? widget.quickLog.reportedRecovery,
                    ));
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Saved — your avatar style updated.')),
                    );
                  },
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'These are your own reports for today only — HIW never estimates them.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Progress timeline sheet: today / this week / this month + milestones.
/// Everything shown is calculated from AvatarDaySnapshot history plus the
/// live check-in streak — no invented history.
Future<void> showAvatarProgressSheet(
  BuildContext context, {
  required List<AvatarDaySnapshot> snapshots,
  required int checkInStreak,
  required bool checkedInToday,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ProgressSheet(
      snapshots: snapshots,
      checkInStreak: checkInStreak,
      checkedInToday: checkedInToday,
    ),
  );
}

class _ProgressSheet extends StatefulWidget {
  final List<AvatarDaySnapshot> snapshots;
  final int checkInStreak;
  final bool checkedInToday;
  const _ProgressSheet({
    required this.snapshots,
    required this.checkInStreak,
    required this.checkedInToday,
  });

  @override
  State<_ProgressSheet> createState() => _ProgressSheetState();
}

class _ProgressSheetState extends State<_ProgressSheet> {
  int _tab = 1; // 0 day, 1 week, 2 month

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = switch (_tab) { 0 => 1, 2 => 30, _ => 7 };
    final label = switch (_tab) { 0 => 'Today', 2 => 'Last 30 days', _ => 'Last 7 days' };
    final window = AvatarProgressService.window(widget.snapshots, days);
    final avgEnergy =
        AvatarProgressService.average(window.map((s) => s.energy));
    final avgHealth =
        AvatarProgressService.average(window.map((s) => s.health));
    final avgSleep =
        AvatarProgressService.average(window.map((s) => s.sleepHours));
    final totalWater = window.fold<int>(0, (a, s) => a + s.waterTicks);
    final activeDays = window.where((s) => (s.activityMinutes ?? 0) >= 20).length;

    final milestones = <String>[];
    if (widget.checkedInToday) milestones.add('Checked in today ✓');
    if (widget.checkInStreak >= 3) {
      milestones.add('${widget.checkInStreak}-day check-in streak');
    }
    if (widget.snapshots.any((s) => s.waterTicks >= 12)) {
      milestones.add('Hydration day — 12+ water glasses logged');
    }
    if (widget.snapshots.length >= 7) {
      milestones.add('First full week of avatar history');
    }
    if (activeDays > 0) milestones.add('Activity goal hit on $activeDays day(s) in view');

    Widget stat(String l, String v) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.5),
            ),
            child: Column(
              children: [
                Text(v,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 2),
                Text(l, style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
              ],
            ),
          ),
        );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Avatar Progress',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              'Built from the days you actually logged in HIW. History grows each day you open this screen.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Day')),
                ButtonSegment(value: 1, label: Text('Week')),
                ButtonSegment(value: 2, label: Text('Month')),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
            const SizedBox(height: 16),
            Text(label,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            if (window.isEmpty)
              Text(
                'No logged days in this view yet. Log meals/water or use today’s quick-log and come back — today’s snapshot saves automatically.',
                style: theme.textTheme.bodyMedium,
              )
            else ...[
              Row(
                children: [
                  stat('Days logged', '${window.length}'),
                  const SizedBox(width: 8),
                  stat('Avg energy',
                      avgEnergy == null ? '—' : '${avgEnergy.round()}%'),
                  const SizedBox(width: 8),
                  stat('Avg HIW health',
                      avgHealth == null ? '—' : '${avgHealth.round()}%'),
                ],
              ),
              const SizedBox(width: 8),
              const SizedBox(height: 8),
              Row(
                children: [
                  stat('Water glasses', '$totalWater'),
                  const SizedBox(width: 8),
                  stat('Avg sleep',
                      avgSleep == null ? '—' : '${avgSleep.toStringAsFixed(1)}h'),
                  const SizedBox(width: 8),
                  stat('Active days', '$activeDays'),
                ],
              ),
            ],
            if (milestones.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text('Milestones',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...milestones.map((m) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(children: [
                      const Icon(Icons.emoji_events_rounded,
                          size: 16, color: Colors.amber),
                      const SizedBox(width: 8),
                      Expanded(child: Text(m)),
                    ]),
                  )),
            ],
            if (widget.snapshots.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text('Timeline',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...widget.snapshots.reversed.take(31).map((s) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          margin: const EdgeInsets.only(top: 4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${s.date} · ${s.stateLabel}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              Text(
                                [
                                  if (s.energy != null) 'Energy ${s.energy!.round()}%',
                                  '${s.calories} kcal',
                                  '${s.waterTicks} water',
                                  if (s.sleepHours != null)
                                    'Sleep ${s.sleepHours!.toStringAsFixed(1)}h',
                                  if (s.activityMinutes != null)
                                    '${s.activityMinutes} min activity',
                                ].join(' · '),
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }
}
