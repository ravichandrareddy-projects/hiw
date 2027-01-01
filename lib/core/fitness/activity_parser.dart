// lib/core/fitness/activity_parser.dart
// Deterministic offline English activity parser (PRD §2):
// e.g. "I walked 30 minutes and did three sets of 15 push-ups"
//   -> [Walking (30 min), Strength: Push-ups (3 x 15)]
import 'fitness_store.dart';

class ParsedActivityDraft {
  final FitnessActivityType type;
  final String title;
  final int? durationMin;
  final double? distanceKm;
  final List<StrengthSet> sets;
  final bool needsClarification;
  final String? clarificationHint;

  const ParsedActivityDraft({
    required this.type,
    required this.title,
    this.durationMin,
    this.distanceKm,
    this.sets = const [],
    this.needsClarification = false,
    this.clarificationHint,
  });
}

class ActivityParser {
  static const _wordNums = <String, int>{
    'a': 1,
    'an': 1,
    'one': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
    'eleven': 11,
    'twelve': 12,
    'fifteen': 15,
    'twenty': 20,
    'thirty': 30,
    'forty': 40,
    'forty-five': 45,
    'fifty': 50,
    'sixty': 60,
  };

  static List<ParsedActivityDraft> parse(String input) {
    final normalized = _normalizeWords(input.trim().toLowerCase());
    if (normalized.isEmpty) return const [];

    final clauses = normalized
        .split(RegExp(r'\s*(?:,|;|\band\b|\bthen\b|\bplus\b)\s*'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final drafts = <ParsedActivityDraft>[];
    for (final c in clauses) {
      final parsed = _parseClause(c);
      if (parsed != null) drafts.add(parsed);
    }
    return drafts;
  }

  static String _normalizeWords(String text) {
    var s = text
        .replaceAll(RegExp(r'\bhalf an hour\b|\bhalf hour\b'), '30 minutes')
        .replaceAll(RegExp(r'\ban hour and a half\b'), '90 minutes')
        .replaceAll(RegExp(r'\ban hour\b|\bone hour\b'), '60 minutes');
    _wordNums.forEach((word, val) {
      s = s.replaceAll(RegExp('\\b$word\\b'), val.toString());
    });
    return s;
  }

  static ParsedActivityDraft? _parseClause(String c) {
    // 1. Strength sets pattern: "3 sets of 15 push-ups [at 20 kg]"
    final setsMatch = RegExp(
      r'(\d+)\s*sets?\s*(?:of\s*)?(\d+)\s*(?:reps?\s*(?:of\s*)?)?([a-z][a-z\s-]{1,28}?)(?:\s*(?:at|with|@)\s*(\d+(?:\.\d+)?)\s*(?:kg|kgs|kilograms?))?$',
    ).firstMatch(c);
    if (setsMatch != null) {
      final count = int.tryParse(setsMatch.group(1)!) ?? 1;
      final reps = int.tryParse(setsMatch.group(2)!) ?? 10;
      var ex = setsMatch.group(3)!.trim();
      ex = ex.replaceFirst(RegExp(r'^(did|do|done)\s+'), '');
      final load = setsMatch.group(4) != null
          ? double.tryParse(setsMatch.group(4)!)
          : null;
      return ParsedActivityDraft(
        type: FitnessActivityType.strength,
        title: _titleCase(ex.isEmpty ? 'Strength' : ex),
        durationMin: (count * 2).clamp(2, 90),
        sets: List.generate(
          count.clamp(1, 20),
          (_) => StrengthSet(reps: reps.clamp(1, 200), weightKg: load),
        ),
      );
    }

    // 2. Duration & distance extractors
    int? mins;
    final minM = RegExp(r'(\d+(?:\.\d+)?)\s*(?:min|mins|minute|minutes)\b')
        .firstMatch(c);
    if (minM != null) mins = double.tryParse(minM.group(1)!)?.round();
    final hrM =
        RegExp(r'(\d+(?:\.\d+)?)\s*(?:hr|hrs|hour|hours)\b').firstMatch(c);
    if (hrM != null) {
      final hMins = ((double.tryParse(hrM.group(1)!) ?? 0) * 60).round();
      mins = (mins ?? 0) + hMins;
    }

    double? distKm;
    final kmM = RegExp(r'(\d+(?:\.\d+)?)\s*(?:km|kms|kilometer|kilometers|kilometre|kilometres)\b')
        .firstMatch(c);
    if (kmM != null) distKm = double.tryParse(kmM.group(1)!);
    final mM = RegExp(r'(\d+)\s*(?:m|meter|meters|metre|metres)\b').firstMatch(c);
    if (mM != null && distKm == null) {
      distKm = (double.tryParse(mM.group(1)!) ?? 0) / 1000.0;
    }

    // 3. Activity type match
    FitnessActivityType? type;
    String? title;
    if (RegExp(r'\b(walk|walked|walking|brisk walk)\b').hasMatch(c)) {
      type = FitnessActivityType.walking;
      title = 'Walking';
    } else if (RegExp(r'\b(run|ran|running|jog|jogged|jogging)\b').hasMatch(c)) {
      type = FitnessActivityType.running;
      title = c.contains('jog') ? 'Jogging' : 'Running';
    } else if (RegExp(r'\b(cycle|cycled|cycling|bike|biked|bicycle)\b').hasMatch(c)) {
      type = FitnessActivityType.cycling;
      title = 'Cycling';
    } else if (RegExp(r'\b(swim|swam|swimming)\b').hasMatch(c)) {
      type = FitnessActivityType.swimming;
      title = 'Swimming';
    } else if (RegExp(r'\b(yoga|stretch|stretching|mobility)\b').hasMatch(c)) {
      type = FitnessActivityType.yoga;
      title = c.contains('stretch') ? 'Stretching' : 'Yoga';
    } else if (RegExp(r'\b(badminton|cricket|football|soccer|basketball|tennis|sports?)\b').hasMatch(c)) {
      type = FitnessActivityType.sports;
      final sm = RegExp(r'\b(badminton|cricket|football|soccer|basketball|tennis)\b').firstMatch(c);
      title = _titleCase(sm?.group(1) ?? 'Sports');
    } else if (RegExp(r'\b(push[\s-]?ups?|pull[\s-]?ups?|squats?|deadlifts?|bench|gym|weights?|strength|workout|plank)\b').hasMatch(c)) {
      type = FitnessActivityType.strength;
      final em = RegExp(r'\b(push[\s-]?ups?|pull[\s-]?ups?|squats?|deadlifts?|bench press|plank)\b').firstMatch(c);
      title = _titleCase(em?.group(1) ?? 'Strength Workout');
    }

    if (type == null) return null;

    // 4. Reps without "sets" (e.g. "20 squats")
    if (type == FitnessActivityType.strength && mins == null) {
      final repM = RegExp(r'(\d+)\s+(push[\s-]?ups?|pull[\s-]?ups?|squats?)')
          .firstMatch(c);
      if (repM != null) {
        final reps = int.tryParse(repM.group(1)!) ?? 10;
        return ParsedActivityDraft(
          type: type,
          title: _titleCase(repM.group(2)!),
          durationMin: 5,
          sets: [StrengthSet(reps: reps)],
        );
      }
    }

    final needsInfo = mins == null && distKm == null;
    return ParsedActivityDraft(
      type: type,
      title: title ?? type.label,
      durationMin: mins,
      distanceKm: distKm,
      needsClarification: needsInfo,
      clarificationHint:
          needsInfo ? 'Add duration (minutes) or distance before saving.' : null,
    );
  }

  static String _titleCase(String s) => s
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');
}
