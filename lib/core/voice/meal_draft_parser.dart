// lib/core/voice/meal_draft_parser.dart
// Shared English multi-item meal & hydration draft parser.
// Reused by in-app mic, food search text mode, scanner text mode, and HIW-T Voice Lab.
// Never drops unmatched items; keeps known quantities intact when another item is ambiguous.
import '../food_search_service.dart';
import 'transcript_normalizer.dart';
import 'voice_models.dart';

class QuickFoodEntry {
  final String id;
  final String name;
  final List<String> aliases;
  final int servingWeightG;
  final int kcalPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatsPer100g;
  final double fiberPer100g;
  final bool requiresQuantity;
  final List<String> prepHints;

  const QuickFoodEntry({
    required this.id,
    required this.name,
    required this.aliases,
    required this.servingWeightG,
    required this.kcalPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatsPer100g,
    required this.fiberPer100g,
    this.requiresQuantity = false,
    this.prepHints = const [],
  });
}

class MealDraftParser {
  /// Built-in compact nutrition table (mirrors HiwLocalDb.seedQuickFoods) so
  /// parsing works instantly in < 5 ms even before the 41-country catalog loads.
  static const List<QuickFoodEntry> quickCatalog = [
    QuickFoodEntry(
      id: 'rice',
      name: 'Steamed White Rice',
      aliases: ['rice', 'white rice', 'cooked rice', 'steamed rice'],
      servingWeightG: 180,
      kcalPer100g: 130,
      proteinPer100g: 2.7,
      carbsPer100g: 28.2,
      fatsPer100g: 0.3,
      fiberPer100g: 0.4,
      requiresQuantity: true,
      prepHints: ['Steamed', 'Fried rice', 'With ghee'],
    ),
    QuickFoodEntry(
      id: 'brown_rice',
      name: 'Brown Rice',
      aliases: ['brown rice'],
      servingWeightG: 180,
      kcalPer100g: 112,
      proteinPer100g: 2.6,
      carbsPer100g: 23.5,
      fatsPer100g: 0.9,
      fiberPer100g: 1.8,
      requiresQuantity: true,
    ),
    QuickFoodEntry(
      id: 'chicken',
      name: 'Chicken (Cooked)',
      aliases: ['chicken', 'chicken breast', 'grilled chicken', 'boiled chicken'],
      servingWeightG: 100,
      kcalPer100g: 165,
      proteinPer100g: 31.0,
      carbsPer100g: 0.0,
      fatsPer100g: 3.6,
      fiberPer100g: 0.0,
      prepHints: ['Grilled', 'Boiled', 'Curry', 'Fried'],
    ),
    QuickFoodEntry(
      id: 'chicken_curry',
      name: 'Chicken Curry',
      aliases: ['chicken curry'],
      servingWeightG: 180,
      kcalPer100g: 145,
      proteinPer100g: 16.0,
      carbsPer100g: 4.5,
      fatsPer100g: 7.0,
      fiberPer100g: 1.0,
      requiresQuantity: true,
    ),
    QuickFoodEntry(
      id: 'chicken_biryani',
      name: 'Chicken Biryani',
      aliases: ['chicken biryani', 'biryani'],
      servingWeightG: 300,
      kcalPer100g: 168,
      proteinPer100g: 9.2,
      carbsPer100g: 22.0,
      fatsPer100g: 4.8,
      fiberPer100g: 1.2,
    ),
    QuickFoodEntry(
      id: 'curd',
      name: 'Plain Curd / Yogurt',
      aliases: ['curd', 'yogurt', 'dahi', 'plain curd'],
      servingWeightG: 100,
      kcalPer100g: 61,
      proteinPer100g: 3.5,
      carbsPer100g: 4.7,
      fatsPer100g: 3.3,
      fiberPer100g: 0.0,
    ),
    QuickFoodEntry(
      id: 'banana',
      name: 'Banana',
      aliases: ['banana', 'bananas'],
      servingWeightG: 118,
      kcalPer100g: 89,
      proteinPer100g: 1.1,
      carbsPer100g: 22.8,
      fatsPer100g: 0.3,
      fiberPer100g: 2.6,
    ),
    QuickFoodEntry(
      id: 'apple',
      name: 'Apple',
      aliases: ['apple', 'apples'],
      servingWeightG: 150,
      kcalPer100g: 52,
      proteinPer100g: 0.3,
      carbsPer100g: 13.8,
      fatsPer100g: 0.2,
      fiberPer100g: 2.4,
    ),
    QuickFoodEntry(
      id: 'boiled_egg',
      name: 'Boiled Egg',
      aliases: ['boiled egg', 'boiled eggs', 'egg', 'eggs'],
      servingWeightG: 50,
      kcalPer100g: 155,
      proteinPer100g: 12.6,
      carbsPer100g: 1.1,
      fatsPer100g: 10.6,
      fiberPer100g: 0.0,
      prepHints: ['Boiled', 'Scrambled', 'Omelette', 'Fried'],
    ),
    QuickFoodEntry(
      id: 'omelette',
      name: 'Egg Omelette',
      aliases: ['omelette', 'omelet'],
      servingWeightG: 100,
      kcalPer100g: 154,
      proteinPer100g: 10.6,
      carbsPer100g: 0.7,
      fatsPer100g: 11.6,
      fiberPer100g: 0.0,
    ),
    QuickFoodEntry(
      id: 'idli',
      name: 'Idli',
      aliases: ['idli', 'idlis', 'idly'],
      servingWeightG: 60,
      kcalPer100g: 146,
      proteinPer100g: 4.0,
      carbsPer100g: 29.0,
      fatsPer100g: 0.6,
      fiberPer100g: 1.5,
    ),
    QuickFoodEntry(
      id: 'dosa',
      name: 'Plain Dosa',
      aliases: ['dosa', 'dosas', 'plain dosa'],
      servingWeightG: 120,
      kcalPer100g: 168,
      proteinPer100g: 3.9,
      carbsPer100g: 29.0,
      fatsPer100g: 3.7,
      fiberPer100g: 1.2,
      prepHints: ['Plain', 'Masala', 'Ghee roast'],
    ),
    QuickFoodEntry(
      id: 'roti',
      name: 'Whole Wheat Roti',
      aliases: ['roti', 'rotis', 'chapati', 'chapatis', 'phulka'],
      servingWeightG: 40,
      kcalPer100g: 297,
      proteinPer100g: 9.0,
      carbsPer100g: 52.0,
      fatsPer100g: 3.7,
      fiberPer100g: 7.0,
    ),
    QuickFoodEntry(
      id: 'dal',
      name: 'Dal (Cooked)',
      aliases: ['dal', 'lentils', 'yellow dal'],
      servingWeightG: 180,
      kcalPer100g: 116,
      proteinPer100g: 6.8,
      carbsPer100g: 17.5,
      fatsPer100g: 2.2,
      fiberPer100g: 4.5,
      requiresQuantity: true,
    ),
    QuickFoodEntry(
      id: 'paneer',
      name: 'Paneer',
      aliases: ['paneer', 'cottage cheese'],
      servingWeightG: 100,
      kcalPer100g: 265,
      proteinPer100g: 18.3,
      carbsPer100g: 1.2,
      fatsPer100g: 20.8,
      fiberPer100g: 0.0,
    ),
    QuickFoodEntry(
      id: 'oats',
      name: 'Rolled Oats (Cooked)',
      aliases: ['oats', 'oatmeal'],
      servingWeightG: 200,
      kcalPer100g: 71,
      proteinPer100g: 2.5,
      carbsPer100g: 12.0,
      fatsPer100g: 1.5,
      fiberPer100g: 1.7,
      requiresQuantity: true,
    ),
    QuickFoodEntry(
      id: 'milk',
      name: 'Whole Milk',
      aliases: ['milk'],
      servingWeightG: 250,
      kcalPer100g: 61,
      proteinPer100g: 3.2,
      carbsPer100g: 4.8,
      fatsPer100g: 3.3,
      fiberPer100g: 0.0,
    ),
    QuickFoodEntry(
      id: 'toast',
      name: 'Whole Wheat Toast',
      aliases: ['toast', 'bread', 'bread slice'],
      servingWeightG: 30,
      kcalPer100g: 265,
      proteinPer100g: 9.4,
      carbsPer100g: 49.0,
      fatsPer100g: 3.2,
      fiberPer100g: 6.0,
    ),
    QuickFoodEntry(
      id: 'salad',
      name: 'Mixed Veg Salad',
      aliases: ['salad', 'veg salad'],
      servingWeightG: 150,
      kcalPer100g: 25,
      proteinPer100g: 1.2,
      carbsPer100g: 4.5,
      fatsPer100g: 0.3,
      fiberPer100g: 2.2,
    ),
    QuickFoodEntry(
      id: 'protein_shake',
      name: 'Whey Protein Scoop',
      aliases: ['protein shake', 'whey', 'whey protein', 'protein scoop'],
      servingWeightG: 30,
      kcalPer100g: 385,
      proteinPer100g: 76.0,
      carbsPer100g: 8.0,
      fatsPer100g: 5.0,
      fiberPer100g: 1.0,
    ),
    QuickFoodEntry(
      id: 'soya_chunks',
      name: 'Soya Chunks (Dry)',
      aliases: ['soya chunks', 'soy chunks', 'meal maker', 'soya', 'tvp'],
      servingWeightG: 50,
      kcalPer100g: 345,
      proteinPer100g: 52.0,
      carbsPer100g: 33.0,
      fatsPer100g: 0.5,
      fiberPer100g: 13.0,
    ),
    QuickFoodEntry(
      id: 'egg_white',
      name: 'Egg White (Boiled)',
      aliases: ['egg white', 'egg whites'],
      servingWeightG: 33,
      kcalPer100g: 52,
      proteinPer100g: 10.9,
      carbsPer100g: 0.7,
      fatsPer100g: 0.2,
      fiberPer100g: 0.0,
    ),
    QuickFoodEntry(
      id: 'rajma',
      name: 'Rajma / Kidney Beans',
      aliases: ['rajma', 'kidney beans'],
      servingWeightG: 180,
      kcalPer100g: 127,
      proteinPer100g: 8.7,
      carbsPer100g: 22.8,
      fatsPer100g: 0.5,
      fiberPer100g: 6.4,
      requiresQuantity: true,
    ),
    QuickFoodEntry(
      id: 'chana',
      name: 'Chickpeas / Chana (Cooked)',
      aliases: ['chana', 'chickpeas', 'chole'],
      servingWeightG: 180,
      kcalPer100g: 164,
      proteinPer100g: 8.9,
      carbsPer100g: 27.4,
      fatsPer100g: 2.6,
      fiberPer100g: 7.6,
      requiresQuantity: true,
    ),
    QuickFoodEntry(
      id: 'fish',
      name: 'Grilled Fish',
      aliases: ['fish', 'grilled fish'],
      servingWeightG: 120,
      kcalPer100g: 145,
      proteinPer100g: 23.0,
      carbsPer100g: 0.0,
      fatsPer100g: 5.5,
      fiberPer100g: 0.0,
    ),
    QuickFoodEntry(
      id: 'almonds',
      name: 'Almonds',
      aliases: ['almond', 'almonds'],
      servingWeightG: 28,
      kcalPer100g: 579,
      proteinPer100g: 21.2,
      carbsPer100g: 21.6,
      fatsPer100g: 49.9,
      fiberPer100g: 12.5,
    ),
    QuickFoodEntry(
      id: 'peanut_butter',
      name: 'Peanut Butter',
      aliases: ['peanut butter'],
      servingWeightG: 16,
      kcalPer100g: 588,
      proteinPer100g: 25.0,
      carbsPer100g: 20.0,
      fatsPer100g: 50.0,
      fiberPer100g: 6.0,
    ),
    QuickFoodEntry(
      id: 'coffee',
      name: 'Coffee with Milk',
      aliases: ['coffee'],
      servingWeightG: 200,
      kcalPer100g: 42,
      proteinPer100g: 1.8,
      carbsPer100g: 4.8,
      fatsPer100g: 1.6,
      fiberPer100g: 0.0,
    ),
    QuickFoodEntry(
      id: 'tea',
      name: 'Milk Tea',
      aliases: ['tea', 'chai'],
      servingWeightG: 180,
      kcalPer100g: 48,
      proteinPer100g: 1.5,
      carbsPer100g: 6.5,
      fatsPer100g: 1.7,
      fiberPer100g: 0.0,
    ),
  ];

  static final RegExp _clauseSplitter =
      RegExp(r'\s*(?:,|(?<!\d)\.(?!\d)|;|\band\b|\bwith\b|\bplus\b|\balso\b|\bthen\b)\s*');
  static final RegExp _qtyRegex = RegExp(
    r'^(\d+(?:\.\d+)?)\s*(g|gm|gms|gram|grams|kg|kilo|kilos|ml|l|litre|liter|litres|liters|bowl|bowls|katori|plate|plates|piece|pieces|pc|pcs|slice|slices|cup|cups|tbsp|tsp|scoop|scoops|glass|glasses|bottle|bottles)?\s*(.*)$',
  );
  static final RegExp _trailingQtyRegex = RegExp(
    r'^([a-z][a-z\s]+?)\s+(\d+(?:\.\d+)?)\s*(g|gm|gms|gram|grams|kg|kilo|kilos|ml|l|litre|liter|litres|liters|bowl|bowls|katori|plate|plates|piece|pieces|pc|pcs|slice|slices|cup|cups|tbsp|tsp|scoop|scoops|glass|glasses|bottle|bottles)?$',
  );

  static int _idSeq = 0;
  static String _nextId(String prefix) => '${prefix}_${++_idSeq}';

  static String _nextOpId() =>
      'd_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}_${++_idSeq}';

  static ParsedMealDraft parse(
    String rawTranscript, {
    ParsedMealDraft? existing,
    DateTime? now,
  }) {
    final baseNow = now ?? DateTime.now();
    final stableOpId =
        (existing != null && existing.opId.isNotEmpty) ? existing.opId : _nextOpId();
    final raw = rawTranscript.trim();
    if (raw.isEmpty) {
      return existing ??
          ParsedMealDraft(
            opId: stableOpId,
            rawTranscript: '',
            localDate: DateTime(baseNow.year, baseNow.month, baseNow.day),
            dateLabel: 'Today',
            mealType: TranscriptNormalizer.defaultMealForHour(baseNow.hour),
            foods: const [],
            waters: const [],
            createdAt: baseNow,
          );
    }

    final ctx = TranscriptNormalizer.analyze(
      raw,
      now: baseNow,
      hasExistingDraft: existing != null,
    );

    if (ctx.isCorrection && existing != null) {
      return _applyCorrection(ctx, raw, existing);
    }

    final foods = existing != null ? List<DraftFoodLine>.from(existing.foods) : <DraftFoodLine>[];
    final waters = existing != null ? List<DraftWaterLine>.from(existing.waters) : <DraftWaterLine>[];

    final clauses = ctx.normalizedText
        .split(_clauseSplitter)
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty);

    for (final clause in clauses) {
      final water = _tryParseWater(clause);
      if (water != null) {
        waters.add(water);
        continue;
      }
      final food = _parseFoodClause(clause);
      if (food != null) {
        foods.add(food);
      }
    }

    return ParsedMealDraft(
      opId: stableOpId,
      rawTranscript: existing == null ? raw : '${existing.rawTranscript} | $raw',
      localDate: (ctx.isBackdated || existing == null)
          ? ctx.localDate
          : existing.localDate,
      dateLabel: (ctx.isBackdated || existing == null)
          ? ctx.dateLabel
          : existing.dateLabel,
      mealType: ctx.mealType ??
          existing?.mealType ??
          TranscriptNormalizer.defaultMealForHour(baseNow.hour),
      foods: foods,
      waters: waters,
      createdAt: existing?.createdAt ?? baseNow,
    );
  }

  static ParsedMealDraft _applyCorrection(
    NormalizedTranscriptContext ctx,
    String raw,
    ParsedMealDraft existing,
  ) {
    final s = ctx.normalizedText;
    final foods = List<DraftFoodLine>.from(existing.foods);
    final waters = List<DraftWaterLine>.from(existing.waters);

    final removeMatch = RegExp(r'(?:remove|delete)\s+([a-z\s]+)').firstMatch(s);
    if (removeMatch != null) {
      final target = removeMatch.group(1)!.trim();
      foods.removeWhere((f) {
        final fn = f.name.toLowerCase();
        return fn.contains(target) ||
            target.contains(fn) ||
            f.rawPhrase.toLowerCase().contains(target);
      });
      if (target.contains('water')) waters.clear();
      return existing.copyWith(
        rawTranscript: '${existing.rawTranscript} | $raw',
        foods: foods,
        waters: waters,
      );
    }

    final stripped = TranscriptNormalizer.normalizeNumbersAndPhrases(
      s
          .replaceFirst(
            RegExp(r'^(actually,?\s*)?(make that|make it|change|update|no,?\s*)\s*'),
            '',
          )
          .replaceAll(RegExp(r'\bto\b'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim(),
    );

    final updatedWater = _tryParseWater(stripped);
    if (updatedWater != null) {
      if (waters.isNotEmpty) {
        waters[waters.length - 1] = updatedWater;
      } else {
        waters.add(updatedWater);
      }
      return existing.copyWith(
        rawTranscript: '${existing.rawTranscript} | $raw',
        waters: waters,
      );
    }

    final updatedFood = _parseFoodClause(stripped);
    if (updatedFood != null) {
      String baseId(String id) => id.replaceFirst(RegExp(r'_\d+$'), '');
      final idx = foods.indexWhere((f) {
        final a = f.name.toLowerCase();
        final b = updatedFood.name.toLowerCase();
        return a == b ||
            a.contains(b) ||
            b.contains(a) ||
            (baseId(f.id) == baseId(updatedFood.id) && !updatedFood.unmatched);
      });
      if (idx >= 0) {
        foods[idx] = updatedFood.copyWith();
      } else {
        foods.add(updatedFood);
      }
    }

    return existing.copyWith(
      rawTranscript: '${existing.rawTranscript} | $raw',
      foods: foods,
      waters: waters,
    );
  }

  static DraftWaterLine? _tryParseWater(String clause) {
    if (!clause.contains('water') && !clause.contains('hydration')) return null;
    final mlMatch =
        RegExp(r'(\d+(?:\.\d+)?)\s*(ml|millilitres|milliliters)\b')
            .firstMatch(clause);
    if (mlMatch != null) {
      final ml = double.tryParse(mlMatch.group(1)!)?.round() ?? 0;
      if (ml > 0) return DraftWaterLine(id: _nextId('water'), volumeMl: ml);
    }
    final lMatch =
        RegExp(r'(\d+(?:\.\d+)?)\s*(l|litre|liter|litres|liters)\b')
            .firstMatch(clause);
    if (lMatch != null) {
      final ml = ((double.tryParse(lMatch.group(1)!) ?? 0) * 1000).round();
      if (ml > 0) return DraftWaterLine(id: _nextId('water'), volumeMl: ml);
    }
    final glassMatch =
        RegExp(r'(\d+(?:\.\d+)?)\s*glass(?:es)?\b').firstMatch(clause);
    if (glassMatch != null) {
      final ml = ((double.tryParse(glassMatch.group(1)!) ?? 1) * 250).round();
      return DraftWaterLine(id: _nextId('water'), volumeMl: ml);
    }
    final bottleMatch =
        RegExp(r'(\d+(?:\.\d+)?)\s*bottle(?:s)?\b').firstMatch(clause);
    if (bottleMatch != null) {
      final ml = ((double.tryParse(bottleMatch.group(1)!) ?? 1) * 500).round();
      return DraftWaterLine(
        id: _nextId('water'),
        volumeMl: ml,
        needsContainerSize: true,
      );
    }
    return DraftWaterLine(
      id: _nextId('water'),
      volumeMl: 250,
      needsContainerSize: true,
    );
  }

  static DraftFoodLine? _parseFoodClause(String rawClause) {
    final cleaned = TranscriptNormalizer.stripFillerWords(rawClause);
    if (cleaned.isEmpty) return null;

    var qty = 1.0;
    var unit = 'serving';
    var hasExplicitQty = false;
    var namePart = cleaned;

    final match = _qtyRegex.firstMatch(cleaned);
    final trailingMatch = match == null ? _trailingQtyRegex.firstMatch(cleaned) : null;
    if (match != null || trailingMatch != null) {
      final qtyStr = match != null ? match.group(1)! : trailingMatch!.group(2)!;
      final rawUnit = ((match != null ? match.group(2) : trailingMatch!.group(3)) ?? '').toLowerCase();
      namePart = ((match != null ? match.group(3) : trailingMatch!.group(1)) ?? '').trim();
      qty = double.tryParse(qtyStr) ?? 1.0;
      hasExplicitQty = true;
      switch (rawUnit) {
        case 'g':
        case 'gm':
        case 'gms':
        case 'gram':
        case 'grams':
          unit = 'g';
          break;
        case 'kg':
        case 'kilo':
        case 'kilos':
          qty *= 1000;
          unit = 'g';
          break;
        case 'ml':
          unit = 'ml';
          break;
        case 'l':
        case 'litre':
        case 'liter':
        case 'litres':
        case 'liters':
          qty *= 1000;
          unit = 'ml';
          break;
        case 'bowl':
        case 'bowls':
        case 'katori':
          unit = 'bowl';
          break;
        case 'plate':
        case 'plates':
          unit = 'plate';
          break;
        case 'slice':
        case 'slices':
          unit = 'slice';
          break;
        case 'cup':
        case 'cups':
          unit = 'cup';
          break;
        case 'tbsp':
          unit = 'tbsp';
          break;
        case 'tsp':
          unit = 'tsp';
          break;
        case 'scoop':
        case 'scoops':
          unit = 'scoop';
          break;
        default:
          unit = 'piece';
      }
    }

    if (namePart.isEmpty) return null;

    final quick = _matchQuickCatalog(namePart);
    if (quick != null) {
      final weightG = _computeWeightG(qty, unit, quick.servingWeightG);
      final factor = weightG / 100.0;
      double r1(double v) => double.parse((v * factor).toStringAsFixed(1));
      return DraftFoodLine(
        id: _nextId(quick.id),
        name: quick.name,
        rawPhrase: rawClause,
        qty: qty,
        unit: unit == 'serving' ? (quick.requiresQuantity ? 'bowl' : 'piece') : unit,
        weightG: weightG,
        calories: (quick.kcalPer100g * factor).round(),
        protein: r1(quick.proteinPer100g),
        carbs: r1(quick.carbsPer100g),
        fats: r1(quick.fatsPer100g),
        fiber: r1(quick.fiberPer100g),
        needsQuantity: !hasExplicitQty && quick.requiresQuantity,
        unmatched: false,
        preparationHints: quick.prepHints,
        confidence: hasExplicitQty ? 0.94 : 0.78,
      );
    }

    // Fallback to existing local FoodSearchService (only if DB is already loaded)
    final hits = FoodSearchService().search(namePart, limit: 1);
    if (hits.isNotEmpty && hits.first.score >= 76) {
      final rec = hits.first.record;
      final weightG = _computeWeightG(qty, unit, rec.servingWeightG);
      final factor = weightG / 100.0;
      double r1(double v) => double.parse((v * factor).toStringAsFixed(1));
      return DraftFoodLine(
        id: _nextId('db'),
        name: rec.name,
        rawPhrase: rawClause,
        qty: qty,
        unit: unit,
        weightG: weightG,
        calories: (rec.caloriesPer100g * factor).round(),
        protein: r1(rec.proteinG),
        carbs: r1(rec.carbsG),
        fats: r1(rec.fatsG),
        fiber: r1(rec.fiberG),
        needsQuantity: !hasExplicitQty,
        unmatched: false,
        confidence: (hits.first.score / 100.0).clamp(0.6, 0.95),
      );
    }

    // Never silently drop an unmatched item (PRD §3 V1)
    return DraftFoodLine(
      id: _nextId('unmatched'),
      name: namePart[0].toUpperCase() + namePart.substring(1),
      rawPhrase: rawClause,
      qty: qty,
      unit: unit,
      weightG: unit == 'g' ? qty.round() : 0,
      calories: 0,
      protein: 0,
      carbs: 0,
      fats: 0,
      fiber: 0,
      needsQuantity: !hasExplicitQty,
      unmatched: true,
      confidence: 0.2,
    );
  }

  static QuickFoodEntry? _matchQuickCatalog(String rawName) {
    final q = rawName.toLowerCase().trim();
    final singular = (q.length > 3 && q.endsWith('s')) ? q.substring(0, q.length - 1) : q;

    // 1. Exact alias match
    for (final e in quickCatalog) {
      if (e.aliases.contains(q) || e.aliases.contains(singular)) {
        return e;
      }
    }
    // 2. Substring match (prefer LONGEST / most specific alias so "chicken curry" beats "chicken")
    QuickFoodEntry? best;
    int bestLen = -1;
    for (final e in quickCatalog) {
      for (final a in e.aliases) {
        if (q.contains(a) && a.length > bestLen) {
          best = e;
          bestLen = a.length;
        }
      }
    }
    if (best != null) return best;
    for (final e in quickCatalog) {
      for (final a in e.aliases) {
        if (a.contains(q) && q.length >= 3 && a.length > bestLen) {
          best = e;
          bestLen = a.length;
        }
      }
    }
    return best;
  }

  static int _computeWeightG(double qty, String unit, int defaultServingG) {
    final raw = switch (unit) {
      'g' || 'ml' => qty.round(),
      'plate' => (qty * defaultServingG * 1.25).round(),
      'tbsp' => (qty * 15).round(),
      'tsp' => (qty * 5).round(),
      _ => (qty * defaultServingG).round(),
    };
    return raw < 1 ? 1 : raw;
  }
}
