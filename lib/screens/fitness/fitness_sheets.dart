// lib/screens/fitness/fitness_sheets.dart
// Interactive sheets for HIW Fitness:
// - Quick natural-language Activity Parser (e.g. "I walked 30 minutes and did three sets of 15 push-ups")
// - Manual Activity / Workout Logger & Editor
// - Active Live Workout Panel (elapsed timer, Pause, Sets/Reps/Load, Rest timer, Save as Routine)
// - Sleep Review / Manual Entry / Nap Sheet
// - Body Weight Logger Sheet
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/fitness/activity_parser.dart';
import '../../core/fitness/fitness_store.dart';
import 'fitness_ui.dart';

Future<void> showLogActivitySheet(
  BuildContext context, {
  FitnessActivityType? initialType,
  FitnessSession? editing,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _LogActivitySheet(
      initialType: initialType,
      editing: editing,
    ),
  );
}

class _LogActivitySheet extends StatefulWidget {
  final FitnessActivityType? initialType;
  final FitnessSession? editing;

  const _LogActivitySheet({this.initialType, this.editing});

  @override
  State<_LogActivitySheet> createState() => _LogActivitySheetState();
}

class _LogActivitySheetState extends State<_LogActivitySheet> {
  final _store = FitnessStore();
  late bool _quickTextMode;
  final _sentenceCtrl = TextEditingController();
  List<ParsedActivityDraft> _parsed = [];

  late FitnessActivityType _type;
  final _titleCtrl = TextEditingController();
  final _durationCtrl = TextEditingController();
  final _distanceCtrl = TextEditingController();
  final _stepsCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  List<StrengthSet> _sets = [];
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _quickTextMode = e == null && widget.initialType == null;
    _type = e?.type ?? widget.initialType ?? FitnessActivityType.walking;
    _titleCtrl.text = e?.title ?? _type.label;
    if (e != null) {
      _durationCtrl.text = e.durationMin.toString();
      if (e.distanceKm != null) _distanceCtrl.text = e.distanceKm!.toString();
      if (e.steps != null) _stepsCtrl.text = e.steps!.toString();
      _notesCtrl.text = e.notes ?? '';
      _sets = List.of(e.sets);
      _selectedDate = e.startedAt;
    } else if (_type == FitnessActivityType.strength) {
      _sets = [const StrengthSet(reps: 10), const StrengthSet(reps: 10)];
    }
  }

  @override
  void dispose() {
    _sentenceCtrl.dispose();
    _titleCtrl.dispose();
    _durationCtrl.dispose();
    _distanceCtrl.dispose();
    _stepsCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _runParse() {
    setState(() {
      _parsed = ActivityParser.parse(_sentenceCtrl.text);
    });
  }

  Future<void> _confirmParsed() async {
    final valid = _parsed.where((p) => !p.needsClarification).toList();
    if (valid.isEmpty) return;
    final opId = FitnessStore.newOpId('voice_fit');
    for (var i = 0; i < valid.length; i++) {
      final d = valid[i];
      final mins = d.durationMin ?? (d.sets.isNotEmpty ? d.sets.length * 2 : 15);
      await _store.logSession(FitnessSession(
        id: FitnessStore.newId('fit'),
        opId: i == 0 ? opId : '${opId}_$i',
        type: d.type,
        title: d.title,
        localDate: FitnessStore.dateKey(_selectedDate),
        startedAt: _selectedDate,
        durationMin: mins,
        distanceKm: d.distanceKm,
        estimatedKcal: _store.estimateActiveKcal(d.type, mins),
        sets: d.sets,
        source: 'text',
      ));
    }
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logged ${valid.length} ${valid.length == 1 ? 'activity' : 'activities'}'),
        ),
      );
    }
  }

  Future<void> _saveManual() async {
    final mins = int.tryParse(_durationCtrl.text.trim()) ?? 0;
    final dist = double.tryParse(_distanceCtrl.text.trim());
    final steps = int.tryParse(_stepsCtrl.text.trim());
    if (mins <= 0 && dist == null && _sets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter duration, distance, or sets first.')),
      );
      return;
    }
    final resolvedMins = mins > 0 ? mins : (_sets.isNotEmpty ? _sets.length * 2 : 10);
    final e = widget.editing;
    final session = FitnessSession(
      id: e?.id ?? FitnessStore.newId('fit'),
      opId: e?.opId ?? FitnessStore.newOpId('fit'),
      type: _type,
      title: _titleCtrl.text.trim().isEmpty ? _type.label : _titleCtrl.text.trim(),
      localDate: FitnessStore.dateKey(_selectedDate),
      startedAt: _selectedDate,
      durationMin: resolvedMins,
      distanceKm: dist,
      steps: steps,
      estimatedKcal: _store.estimateActiveKcal(_type, resolvedMins),
      sets: _sets,
      source: e?.source ?? 'manual',
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );
    await _store.logSession(session);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      margin: EdgeInsets.only(top: 48.h),
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h + bottom),
      decoration: BoxDecoration(
        color: FitnessPalette.bgTop,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
        border: Border.all(color: FitnessPalette.border),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(99.r),
                ),
              ),
            ),
            SizedBox(height: 12.h),
            Row(
              children: [
                Text(
                  widget.editing != null ? 'Edit Activity' : 'Log Activity',
                  style: TextStyle(
                    color: FitnessPalette.text,
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                if (widget.editing == null)
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('Quick')),
                      ButtonSegment(value: false, label: Text('Manual')),
                    ],
                    selected: {_quickTextMode},
                    onSelectionChanged: (s) =>
                        setState(() => _quickTextMode = s.first),
                    style: ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      textStyle: WidgetStatePropertyAll(
                        TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 12.h),
            if (_quickTextMode) ...[
              Text(
                'Type naturally (offline parser) — e.g.\n"I walked 30 minutes and did three sets of 15 push-ups"',
                style: TextStyle(color: FitnessPalette.muted, fontSize: 12.sp),
              ),
              SizedBox(height: 8.h),
              TextField(
                controller: _sentenceCtrl,
                autofocus: true,
                maxLines: 3,
                style: const TextStyle(color: FitnessPalette.text),
                decoration: InputDecoration(
                  hintText: 'Walked 30 minutes, 3 sets of 15 push-ups…',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: FitnessPalette.card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14.r),
                    borderSide: const BorderSide(color: FitnessPalette.border),
                  ),
                ),
                onChanged: (_) => _runParse(),
              ),
              SizedBox(height: 10.h),
              if (_parsed.isNotEmpty) ...[
                Text(
                  'Detected (${_parsed.length})',
                  style: TextStyle(
                    color: FitnessPalette.mint,
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 6.h),
                for (final p in _parsed)
                  Padding(
                    padding: EdgeInsets.only(bottom: 6.h),
                    child: FitnessCard(
                      padding: EdgeInsets.all(10.r),
                      borderColor: p.needsClarification
                          ? FitnessPalette.amber.withValues(alpha: 0.5)
                          : FitnessPalette.lime.withValues(alpha: 0.4),
                      child: Row(
                        children: [
                          Icon(
                            FitnessPalette.iconFor(p.type),
                            color: FitnessPalette.colorFor(p.type),
                            size: 20.r,
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.title,
                                  style: TextStyle(
                                    color: FitnessPalette.text,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.sp,
                                  ),
                                ),
                                Text(
                                  p.needsClarification
                                      ? (p.clarificationHint ?? 'Needs duration')
                                      : [
                                          if (p.durationMin != null) '${p.durationMin} min',
                                          if (p.distanceKm != null) '${p.distanceKm} km',
                                          if (p.sets.isNotEmpty)
                                            '${p.sets.length} × ${p.sets.first.reps}${p.sets.first.weightKg != null ? ' @ ${p.sets.first.weightKg} kg' : ''}',
                                        ].join(' • '),
                                  style: TextStyle(
                                    color: p.needsClarification
                                        ? FitnessPalette.amber
                                        : FitnessPalette.muted,
                                    fontSize: 11.sp,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                SizedBox(height: 6.h),
              ],
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: FitnessPalette.lime,
                    foregroundColor: const Color(0xFF04140B),
                    padding: EdgeInsets.symmetric(vertical: 13.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  icon: const Icon(Icons.check_rounded),
                  label: Text(
                    _parsed.any((p) => !p.needsClarification)
                        ? 'Confirm ${_parsed.where((p) => !p.needsClarification).length} activities'
                        : 'Parse activity',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  onPressed: _parsed.any((p) => !p.needsClarification)
                      ? _confirmParsed
                      : _runParse,
                ),
              ),
            ] else ...[
              // Activity type chips
              Wrap(
                spacing: 6.w,
                runSpacing: 6.h,
                children: FitnessActivityType.values.map((t) {
                  final sel = _type == t;
                  return ChoiceChip(
                    selected: sel,
                    label: Text(t.label),
                    avatar: Icon(
                      FitnessPalette.iconFor(t),
                      size: 16.r,
                      color: sel ? const Color(0xFF04140B) : FitnessPalette.colorFor(t),
                    ),
                    selectedColor: FitnessPalette.lime,
                    backgroundColor: FitnessPalette.card,
                    labelStyle: TextStyle(
                      color: sel ? const Color(0xFF04140B) : FitnessPalette.text,
                      fontWeight: FontWeight.w700,
                      fontSize: 11.sp,
                    ),
                    onSelected: (_) => setState(() {
                      _type = t;
                      if (_titleCtrl.text.trim().isEmpty ||
                          FitnessActivityType.values.any((e) => e.label == _titleCtrl.text.trim())) {
                        _titleCtrl.text = t.label;
                      }
                      if (t == FitnessActivityType.strength && _sets.isEmpty) {
                        _sets = [const StrengthSet(reps: 10), const StrengthSet(reps: 10)];
                      }
                    }),
                  );
                }).toList(),
              ),
              SizedBox(height: 10.h),
              _field(_titleCtrl, 'Title (e.g. Morning Walk, Push-ups)'),
              SizedBox(height: 8.h),
              Row(
                children: [
                  Expanded(
                    child: _field(_durationCtrl, 'Duration (min)',
                        keyboard: TextInputType.number),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: _field(_distanceCtrl, 'Distance (km, opt)',
                        keyboard: const TextInputType.numberWithOptions(decimal: true)),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
              if (_type.isCardio)
                Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: _field(_stepsCtrl, 'Steps (optional manual entry)',
                      keyboard: TextInputType.number),
                ),
              if (_type == FitnessActivityType.strength) ...[
                Row(
                  children: [
                    Text(
                      'Sets (${_sets.length})',
                      style: TextStyle(
                        color: FitnessPalette.amber,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.sp,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () {
                        final prev = _sets.isNotEmpty
                            ? _sets.last
                            : const StrengthSet(reps: 10);
                        setState(() => _sets.add(prev));
                      },
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Add set'),
                    ),
                  ],
                ),
                for (var i = 0; i < _sets.length; i++)
                  Padding(
                    padding: EdgeInsets.only(bottom: 6.h),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 48.w,
                          child: Text(
                            'Set ${i + 1}',
                            style: TextStyle(color: FitnessPalette.muted, fontSize: 11.sp),
                          ),
                        ),
                        Expanded(
                          child: _inlineNum(
                            label: 'Reps',
                            initial: _sets[i].reps.toString(),
                            onChanged: (v) {
                              final r = int.tryParse(v) ?? 0;
                              _sets[i] = _sets[i].copyWith(reps: r);
                            },
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: _inlineNum(
                            label: 'Load (kg)',
                            initial: _sets[i].weightKg?.toString() ?? '',
                            decimal: true,
                            onChanged: (v) {
                              final w = double.tryParse(v);
                              _sets[i] = StrengthSet(
                                reps: _sets[i].reps,
                                weightKg: w,
                                completed: _sets[i].completed,
                              );
                            },
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white38, size: 18),
                          onPressed: () => setState(() => _sets.removeAt(i)),
                        ),
                      ],
                    ),
                  ),
              ],
              _field(_notesCtrl, 'Notes (optional)'),
              SizedBox(height: 10.h),
              Text(
                'Active energy is estimated from duration & type, kept strictly separate from calorie intake.',
                style: TextStyle(color: FitnessPalette.muted, fontSize: 10.sp),
              ),
              SizedBox(height: 12.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: FitnessPalette.lime,
                    foregroundColor: const Color(0xFF04140B),
                    padding: EdgeInsets.symmetric(vertical: 13.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  onPressed: _saveManual,
                  child: const Text(
                    'Save Activity',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label,
      {TextInputType? keyboard}) {
    return TextField(
      controller: c,
      keyboardType: keyboard,
      style: TextStyle(color: FitnessPalette.text, fontSize: 13.sp),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: FitnessPalette.muted, fontSize: 12.sp),
        filled: true,
        fillColor: FitnessPalette.card,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: FitnessPalette.border),
        ),
      ),
    );
  }

  Widget _inlineNum({
    required String label,
    required String initial,
    required ValueChanged<String> onChanged,
    bool decimal = false,
  }) {
    return TextFormField(
      initialValue: initial,
      keyboardType: decimal
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.number,
      style: TextStyle(color: FitnessPalette.text, fontSize: 12.sp),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: FitnessPalette.muted, fontSize: 10.sp),
        isDense: true,
        filled: true,
        fillColor: FitnessPalette.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10.r),
          borderSide: const BorderSide(color: FitnessPalette.border),
        ),
      ),
      onChanged: onChanged,
    );
  }
}

Future<void> showActiveWorkoutSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _ActiveWorkoutSheet(),
  );
}

class _ActiveWorkoutSheet extends StatefulWidget {
  const _ActiveWorkoutSheet();

  @override
  State<_ActiveWorkoutSheet> createState() => _ActiveWorkoutSheetState();
}

class _ActiveWorkoutSheetState extends State<_ActiveWorkoutSheet> {
  final _store = FitnessStore();
  Timer? _ticker;
  int _restRemaining = 0;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_restRemaining > 0) _restRemaining--;
      });
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final w = _store.activeWorkout;
        if (w == null) return const SizedBox.shrink();
        final color = FitnessPalette.colorFor(w.type);
        return Container(
          padding: EdgeInsets.fromLTRB(
              16.w, 12.h, 16.w, 20.h + MediaQuery.of(context).padding.bottom),
          decoration: BoxDecoration(
            color: FitnessPalette.bgTop,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(99.r),
                  ),
                ),
                SizedBox(height: 12.h),
                Row(
                  children: [
                    Icon(FitnessPalette.iconFor(w.type), color: color),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        w.title,
                        style: TextStyle(
                          color: FitnessPalette.text,
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: FitnessPalette.coral),
                      tooltip: 'Discard workout',
                      onPressed: () async {
                        await _store.discardActiveWorkout();
                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                Text(
                  fmtElapsed(w.elapsedSeconds),
                  style: TextStyle(
                    color: color,
                    fontSize: 38.sp,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  w.isPaused ? 'Paused • saved locally' : 'In progress • survives exit',
                  style: TextStyle(color: FitnessPalette.muted, fontSize: 11.sp),
                ),
                SizedBox(height: 12.h),
                // Rest timer pill
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_restRemaining > 0)
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                        decoration: BoxDecoration(
                          color: FitnessPalette.cyan.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(99.r),
                          border: Border.all(color: FitnessPalette.cyan),
                        ),
                        child: Text(
                          'Rest: ${_restRemaining}s',
                          style: TextStyle(
                            color: FitnessPalette.cyan,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.sp,
                          ),
                        ),
                      )
                    else ...[
                      TextButton.icon(
                        onPressed: () => setState(() => _restRemaining = 60),
                        icon: const Icon(Icons.timer_outlined, size: 16),
                        label: const Text('Rest 60s'),
                      ),
                      TextButton.icon(
                        onPressed: () => setState(() => _restRemaining = 90),
                        icon: const Icon(Icons.timer_outlined, size: 16),
                        label: const Text('Rest 90s'),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 8.h),
                // Sets checklist
                Row(
                  children: [
                    Text(
                      'Sets (${w.sets.where((s) => s.completed).length}/${w.sets.length})',
                      style: TextStyle(
                        color: FitnessPalette.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.sp,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () {
                        final prev = w.sets.isNotEmpty
                            ? w.sets.last
                            : const StrengthSet(reps: 10);
                        _store.updateActiveWorkout(
                          w.copyWith(sets: [...w.sets, prev.copyWith(completed: false)]),
                        );
                      },
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Add set'),
                    ),
                  ],
                ),
                for (var i = 0; i < w.sets.length; i++)
                  Padding(
                    padding: EdgeInsets.only(bottom: 6.h),
                    child: FitnessCard(
                      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                      child: Row(
                        children: [
                          Checkbox(
                            value: w.sets[i].completed,
                            activeColor: FitnessPalette.lime,
                            onChanged: (v) {
                              final next = List.of(w.sets);
                              next[i] = next[i].copyWith(completed: v ?? false);
                              _store.updateActiveWorkout(w.copyWith(sets: next));
                            },
                          ),
                          Expanded(
                            child: Text(
                              'Set ${i + 1}: ${w.sets[i].reps} reps'
                              '${w.sets[i].weightKg != null ? ' • ${w.sets[i].weightKg} kg' : ''}',
                              style: TextStyle(
                                color: FitnessPalette.text,
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                SizedBox(height: 12.h),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: FitnessPalette.text,
                          side: const BorderSide(color: FitnessPalette.border),
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                        icon: Icon(w.isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded),
                        label: Text(w.isPaused ? 'Resume' : 'Pause'),
                        onPressed: () => _store.togglePauseActiveWorkout(),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: FitnessPalette.lime,
                          foregroundColor: const Color(0xFF04140B),
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                        icon: const Icon(Icons.check_rounded),
                        label: const Text(
                          'Finish & Save',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        onPressed: () async {
                          final saved = await _store.finishActiveWorkout();
                          if (context.mounted) {
                            Navigator.pop(context);
                            if (saved != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Saved ${saved.title} (${saved.durationMin} min)'),
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                TextButton.icon(
                  onPressed: () async {
                    await _store.saveRoutine(WorkoutRoutine(
                      id: FitnessStore.newId('rt'),
                      name: w.title,
                      type: w.type,
                      defaultDurationMin: (w.elapsedSeconds / 60).ceil().clamp(5, 180),
                      defaultDistanceKm: w.distanceKm,
                      defaultSets: w.sets,
                    ));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Saved "${w.title}" as routine')),
                      );
                    }
                  },
                  icon: const Icon(Icons.bookmark_add_outlined, size: 16),
                  label: const Text('Save as reusable routine'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

Future<void> showSleepReviewSheet(
  BuildContext context, {
  PendingSleep? fromPending,
  SleepSession? editing,
  bool isNapDefault = false,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SleepReviewSheet(
      fromPending: fromPending,
      editing: editing,
      isNapDefault: isNapDefault,
    ),
  );
}

class _SleepReviewSheet extends StatefulWidget {
  final PendingSleep? fromPending;
  final SleepSession? editing;
  final bool isNapDefault;

  const _SleepReviewSheet({
    this.fromPending,
    this.editing,
    this.isNapDefault = false,
  });

  @override
  State<_SleepReviewSheet> createState() => _SleepReviewSheetState();
}

class _SleepReviewSheetState extends State<_SleepReviewSheet> {
  final _store = FitnessStore();
  late DateTime _start;
  late DateTime _end;
  late int _interruptions;
  late bool _isNap;
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    final p = widget.fromPending;
    final now = DateTime.now();
    _end = e?.endTime ?? now;
    _start = e?.startTime ??
        p?.startTime ??
        now.subtract(Duration(hours: widget.isNapDefault ? 1 : 7));
    _interruptions = e?.interruptions ?? 0;
    _isNap = e?.isNap ?? widget.isNapDefault;
    _notesCtrl.text = e?.notes ?? '';
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime(bool isStart) async {
    final base = isStart ? _start : _end;
    final d = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (t == null || !mounted) return;
    final next = DateTime(d.year, d.month, d.day, t.hour, t.minute);
    setState(() {
      if (isStart) {
        _start = next;
      } else {
        _end = next;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final mins = _end.difference(_start).inMinutes;
    final valid = mins > 0 && mins <= 1440;
    final durLabel = valid ? '${mins ~/ 60}h ${mins % 60}m' : 'Invalid range';
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 18.h + bottom),
      decoration: BoxDecoration(
        color: FitnessPalette.bgTop,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
        border: Border.all(color: FitnessPalette.sleep.withValues(alpha: 0.45)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(99.r),
              ),
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            widget.editing != null
                ? 'Edit Sleep Session'
                : (widget.fromPending != null ? 'Wake Up & Review' : (_isNap ? 'Log Nap' : 'Log Sleep')),
            style: TextStyle(
              color: FitnessPalette.text,
              fontSize: 18.sp,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Time in bed: $durLabel  •  Attributed to ${fmtShortDate(_end)}',
            style: TextStyle(
              color: valid ? FitnessPalette.sleep : FitnessPalette.coral,
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: FitnessCard(
                  onTap: () => _pickDateTime(true),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Start', style: TextStyle(color: FitnessPalette.muted, fontSize: 10.sp)),
                      SizedBox(height: 2.h),
                      Text('${fmtShortDate(_start)}, ${fmtClock(_start)}',
                          style: TextStyle(color: FitnessPalette.text, fontWeight: FontWeight.w700, fontSize: 12.sp)),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: FitnessCard(
                  onTap: () => _pickDateTime(false),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Wake up', style: TextStyle(color: FitnessPalette.muted, fontSize: 10.sp)),
                      SizedBox(height: 2.h),
                      Text('${fmtShortDate(_end)}, ${fmtClock(_end)}',
                          style: TextStyle(color: FitnessPalette.text, fontWeight: FontWeight.w700, fontSize: 12.sp)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              Text('Interruptions', style: TextStyle(color: FitnessPalette.text, fontSize: 13.sp)),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.remove_circle_outline, color: FitnessPalette.muted),
                onPressed: _interruptions > 0 ? () => setState(() => _interruptions--) : null,
              ),
              Text('$_interruptions',
                  style: TextStyle(color: FitnessPalette.text, fontSize: 14.sp, fontWeight: FontWeight.w800)),
              IconButton(
                icon: const Icon(Icons.add_circle_outline, color: FitnessPalette.sleep),
                onPressed: () => setState(() => _interruptions++),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Mark as nap', style: TextStyle(color: FitnessPalette.text, fontSize: 13.sp)),
            activeThumbColor: FitnessPalette.sleep,
            value: _isNap,
            onChanged: (v) => setState(() => _isNap = v),
          ),
          Text(
            'Self-reported entry — wearable sleep stages appear only when supplied by a connected device.',
            style: TextStyle(color: FitnessPalette.muted, fontSize: 10.sp),
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              if (widget.fromPending != null)
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: FitnessPalette.coral,
                      side: const BorderSide(color: FitnessPalette.coral),
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                    ),
                    onPressed: () async {
                      await _store.discardPendingSleep();
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: const Text('Discard'),
                  ),
                ),
              if (widget.fromPending != null) SizedBox(width: 8.w),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: FitnessPalette.sleep,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  onPressed: valid
                      ? () async {
                          await _store.saveSleep(
                            SleepSession(
                              id: widget.editing?.id ?? FitnessStore.newId('slp'),
                              wakeDate: FitnessStore.dateKey(_end),
                              startTime: _start,
                              endTime: _end,
                              startTzOffsetMin: _start.timeZoneOffset.inMinutes,
                              endTzOffsetMin: _end.timeZoneOffset.inMinutes,
                              interruptions: _interruptions,
                              isNap: _isNap,
                              source: widget.editing?.source ?? 'manual',
                              notes: _notesCtrl.text.trim().isEmpty
                                  ? null
                                  : _notesCtrl.text.trim(),
                            ),
                            clearPending: widget.fromPending != null,
                          );
                          if (context.mounted) Navigator.pop(context);
                        }
                      : null,
                  child: const Text('Save Sleep',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> showLogWeightSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _LogWeightSheet(),
  );
}

class _LogWeightSheet extends StatefulWidget {
  const _LogWeightSheet();

  @override
  State<_LogWeightSheet> createState() => _LogWeightSheetState();
}

class _LogWeightSheetState extends State<_LogWeightSheet> {
  final _store = FitnessStore();
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (_store.weights.isNotEmpty) {
      _ctrl.text = _store.weights.last.weightKg.toStringAsFixed(1);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 18.h + bottom),
      decoration: BoxDecoration(
        color: FitnessPalette.bgTop,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
        border: Border.all(color: FitnessPalette.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Log Body Weight',
            style: TextStyle(
              color: FitnessPalette.text,
              fontSize: 18.sp,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 10.h),
          TextField(
            controller: _ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(
                color: FitnessPalette.text,
                fontSize: 22.sp,
                fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              suffixText: 'kg',
              suffixStyle: TextStyle(color: FitnessPalette.mint, fontSize: 16.sp),
              filled: true,
              fillColor: FitnessPalette.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14.r),
                borderSide: const BorderSide(color: FitnessPalette.border),
              ),
            ),
          ),
          SizedBox(height: 12.h),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: FitnessPalette.cyan,
                foregroundColor: const Color(0xFF041418),
                padding: EdgeInsets.symmetric(vertical: 13.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
              onPressed: () async {
                final v = double.tryParse(_ctrl.text.trim());
                if (v == null || v <= 10 || v > 400) return;
                await _store.logWeight(v);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save Weight',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }
}
