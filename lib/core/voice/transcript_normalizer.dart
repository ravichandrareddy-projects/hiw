// lib/core/voice/transcript_normalizer.dart
// Hardened English-only normalizer (mirrored 1:1 with Kotlin EnglishMealParser).
// Supports Indian English spellings/pronunciations, spoken decimals, and compound fractions.
// No Telugu or non-English transliteration rules in this release.
import '../food_item.dart';

class NormalizedTranscriptContext {
  final String normalizedText;
  final DateTime localDate;
  final String dateLabel;
  final MealType? mealType;
  final bool isBackdated;
  final bool isCorrection;

  const NormalizedTranscriptContext({
    required this.normalizedText,
    required this.localDate,
    required this.dateLabel,
    required this.mealType,
    required this.isBackdated,
    required this.isCorrection,
  });
}

class TranscriptNormalizer {
  static const Map<String, String> _wordNumbers = {
    'twenty': '20',
    'fifteen': '15',
    'twelve': '12',
    'eleven': '11',
    'zero': '0',
    'one': '1',
    'single': '1',
    'two': '2',
    'double': '2',
    'three': '3',
    'four': '4',
    'five': '5',
    'six': '6',
    'seven': '7',
    'eight': '8',
    'nine': '9',
    'ten': '10',
    'a': '1',
    'an': '1',
    'half': '0.5',
    'quarter': '0.25',
  };

  static const Map<String, String> _indianEnglishAliases = {
    'idly': 'idli',
    'idlies': 'idlis',
    'dosai': 'dosa',
    'biriyani': 'biryani',
    'briyani': 'biryani',
    'chapathi': 'chapati',
    'phulka': 'roti',
    'sambhar': 'sambar',
    'omlet': 'omelette',
    'omelet': 'omelette',
    'yoghurt': 'yogurt',
    'dahi': 'curd',
    'chiken': 'chicken',
    'protien': 'protein',
    'boild': 'boiled',
    'bananna': 'banana',
    'grammes': 'grams',
    'gramme': 'gram',
    'katori': 'bowl',
    'katoris': 'bowls',
    'lite': 'litre',
  };

  static String normalizeIndianEnglish(String input) {
    var s = input;
    _indianEnglishAliases.forEach((from, to) {
      s = s.replaceAll(RegExp(r'\b' + from + r'\b'), to);
    });
    return s;
  }

  static String normalizeNumbersAndPhrases(String input) {
    var s = normalizeIndianEnglish(input)
        .replaceAll(RegExp(r'\bhalf a (litre|liter)\b'), '500 ml')
        .replaceAll(RegExp(r'\bhalf (litre|liter)\b'), '500 ml')
        .replaceAll(RegExp(r'\bquarter (litre|liter)\b'), '250 ml')
        .replaceAll(
          RegExp(r'\bone and a half\b|\bone and half\b|\b1 and a half\b|\b1 and half\b'),
          '1.5',
        )
        .replaceAll(
          RegExp(r'\btwo and a half\b|\btwo and half\b|\b2 and a half\b|\b2 and half\b'),
          '2.5',
        )
        .replaceAll(
          RegExp(r'\bthree and a half\b|\bthree and half\b|\b3 and a half\b|\b3 and half\b'),
          '3.5',
        )
        .replaceAll(RegExp(r'\bthree quarters\b'), '0.75')
        .replaceAll(RegExp(r'\ba dozen\b'), '12')
        .replaceAll(RegExp(r'\bcouple of\b|\ba couple\b'), '2')
        .replaceAll(RegExp(r'\bzero point five\b'), '0.5')
        .replaceAll(RegExp(r'\bone point five\b'), '1.5')
        .replaceAll(RegExp(r'\btwo point five\b'), '2.5')
        .replaceAll(RegExp(r'\bone (litre|liter)\b|\ba (litre|liter)\b'), '1000 ml');

    _wordNumbers.forEach((word, digit) {
      s = s.replaceAll(RegExp(r'\b' + word + r'\b'), digit);
    });

    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static NormalizedTranscriptContext analyze(
    String raw, {
    DateTime? now,
    bool hasExistingDraft = false,
  }) {
    final baseNow = now ?? DateTime.now();
    var s = raw.toLowerCase().trim();
    s = s.replaceAll(RegExp(r'[\u2019\u2018]'), "'");

    final isBackdated = s.contains('yesterday');
    final date = isBackdated
        ? DateTime(baseNow.year, baseNow.month, baseNow.day)
            .subtract(const Duration(days: 1))
        : DateTime(baseNow.year, baseNow.month, baseNow.day);
    final dateLabel = isBackdated ? 'Yesterday' : 'Today';

    MealType? meal;
    if (s.contains('breakfast') || s.contains('morning')) {
      meal = MealType.breakfast;
    } else if (s.contains('lunch') || s.contains('afternoon')) {
      meal = MealType.lunch;
    } else if (s.contains('dinner') || s.contains('night')) {
      meal = MealType.dinner;
    } else if (s.contains('snack') || s.contains('evening')) {
      meal = MealType.snack;
    }

    final isCorrection = hasExistingDraft &&
        (s.startsWith('actually') ||
            s.contains('make that') ||
            s.contains('make it') ||
            s.startsWith('change ') ||
            s.startsWith('update ') ||
            s.startsWith('remove ') ||
            s.startsWith('delete ') ||
            s.startsWith('no '));

    s = normalizeNumbersAndPhrases(s);

    return NormalizedTranscriptContext(
      normalizedText: s,
      localDate: date,
      dateLabel: dateLabel,
      mealType: meal,
      isBackdated: isBackdated,
      isCorrection: isCorrection,
    );
  }

  static MealType defaultMealForHour(int hour) {
    if (hour >= 5 && hour < 11) return MealType.breakfast;
    if (hour >= 11 && hour < 16) return MealType.lunch;
    if (hour >= 16 && hour < 19) return MealType.snack;
    return MealType.dinner;
  }

  static String stripFillerWords(String clause) {
    return clause
        .replaceAll(
          RegExp(
            r'\b(yesterday|today|this morning|morning|afternoon|evening|night|at|for|breakfast|lunch|dinner|snacks?|i|ate|had|drank|drink|eat|eating|some|of|the|my|me)\b',
          ),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
