import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'food_item.dart';

class FoodNutritionRecord {
  final String name;
  final String region;
  final String diet;
  final String mealType;
  final String servingUnit;
  final int servingWeightG;
  final int caloriesPer100g;
  final double proteinG;
  final double carbsG;
  final double fatsG;
  final double fiberG;
  final double healthyScore;

  // Micronutrients per 100g
  final double vitaminAUg;
  final double vitaminCMg;
  final double vitaminB6Mg;
  final double calciumMg;
  final double ironMg;
  final double potassiumMg;
  final double magnesiumMg;
  final double sodiumMg;
  final double zincMg;

  const FoodNutritionRecord({
    required this.name,
    required this.region,
    required this.diet,
    required this.mealType,
    required this.servingUnit,
    required this.servingWeightG,
    required this.caloriesPer100g,
    required this.proteinG,
    required this.carbsG,
    required this.fatsG,
    required this.fiberG,
    required this.healthyScore,
    required this.vitaminAUg,
    required this.vitaminCMg,
    required this.vitaminB6Mg,
    required this.calciumMg,
    required this.ironMg,
    required this.potassiumMg,
    required this.magnesiumMg,
    required this.sodiumMg,
    required this.zincMg,
  });

  factory FoodNutritionRecord.fromJson(Map<String, dynamic> json) {
    final micros = json['micronutrients_per_100g'] as Map<String, dynamic>? ?? {};
    return FoodNutritionRecord(
      name: json['name'] as String? ?? '',
      region: json['region'] as String? ?? 'India',
      diet: json['diet'] as String? ?? 'Veg',
      mealType: json['meal_type'] as String? ?? 'Lunch',
      servingUnit: json['serving_unit'] as String? ?? '1 serving',
      servingWeightG: (json['serving_weight_g'] as num?)?.toInt() ?? 150,
      caloriesPer100g: (json['calories_per_100g'] as num?)?.toInt() ?? 100,
      proteinG: (json['protein_g'] as num?)?.toDouble() ?? 0.0,
      carbsG: (json['carbs_g'] as num?)?.toDouble() ?? 0.0,
      fatsG: (json['fats_g'] as num?)?.toDouble() ?? 0.0,
      fiberG: (json['fiber_g'] as num?)?.toDouble() ?? 0.0,
      healthyScore: (json['healthy_score'] as num?)?.toDouble() ?? 75.0,
      vitaminAUg: (micros['vitamin_a_ug'] as num?)?.toDouble() ?? 0.0,
      vitaminCMg: (micros['vitamin_c_mg'] as num?)?.toDouble() ?? 0.0,
      vitaminB6Mg: (micros['vitamin_b6_mg'] as num?)?.toDouble() ?? 0.0,
      calciumMg: (micros['calcium_mg'] as num?)?.toDouble() ?? 0.0,
      ironMg: (micros['iron_mg'] as num?)?.toDouble() ?? 0.0,
      potassiumMg: (micros['potassium_mg'] as num?)?.toDouble() ?? 0.0,
      magnesiumMg: (micros['magnesium_mg'] as num?)?.toDouble() ?? 0.0,
      sodiumMg: (micros['sodium_mg'] as num?)?.toDouble() ?? 0.0,
      zincMg: (micros['zinc_mg'] as num?)?.toDouble() ?? 0.0,
    );
  }

  /// Parse compact 21-column tab-separated line on demand without Map overhead.
  factory FoodNutritionRecord.fromTsvLine(String line) {
    final c = line.split('\t');
    int asInt(int idx, int def) =>
        idx < c.length ? (int.tryParse(c[idx]) ?? double.tryParse(c[idx])?.round() ?? def) : def;
    double asDbl(int idx, [double def = 0.0]) =>
        idx < c.length ? (double.tryParse(c[idx]) ?? def) : def;

    return FoodNutritionRecord(
      name: c.isNotEmpty ? c[0] : '',
      region: c.length > 1 && c[1].isNotEmpty ? c[1] : 'Global',
      diet: c.length > 2 && c[2].isNotEmpty ? c[2] : 'Standard',
      mealType: c.length > 3 && c[3].isNotEmpty ? c[3] : 'Meal',
      servingUnit: c.length > 4 && c[4].isNotEmpty ? c[4] : '1 serving',
      servingWeightG: asInt(5, 100),
      caloriesPer100g: asInt(6, 0),
      proteinG: asDbl(7),
      carbsG: asDbl(8),
      fatsG: asDbl(9),
      fiberG: asDbl(10),
      healthyScore: asDbl(11, 75.0),
      vitaminAUg: asDbl(12),
      vitaminCMg: asDbl(13),
      vitaminB6Mg: asDbl(14),
      calciumMg: asDbl(15),
      ironMg: asDbl(16),
      potassiumMg: asDbl(17),
      magnesiumMg: asDbl(18),
      sodiumMg: asDbl(19),
      zincMg: asDbl(20),
    );
  }

  /// Convert to FoodItem scaled by portion quantity
  FoodItem toFoodItem({double quantityMultiplier = 1.0, MealType? overrideMealType}) {
    final effectiveGrams = servingWeightG * quantityMultiplier;
    final factor = effectiveGrams / 100.0;

    MealType mType = overrideMealType ?? MealType.lunch;
    if (overrideMealType == null) {
      final mt = mealType.toLowerCase();
      if (mt.contains('break')) {
        mType = MealType.breakfast;
      } else if (mt.contains('dinner')) {
        mType = MealType.dinner;
      } else if (mt.contains('snack')) {
        mType = MealType.snack;
      }
    }

    return FoodItem(
      name: name,
      mealType: mType,
      calories: (caloriesPer100g * factor).round(),
      protein: double.parse((proteinG * factor).toStringAsFixed(1)),
      carbs: double.parse((carbsG * factor).toStringAsFixed(1)),
      fats: double.parse((fatsG * factor).toStringAsFixed(1)),
      fiber: double.parse((fiberG * factor).toStringAsFixed(1)),
      vitaminA: double.parse((vitaminAUg * factor).toStringAsFixed(1)),
      vitaminC: double.parse((vitaminCMg * factor).toStringAsFixed(1)),
      vitaminB6: double.parse((vitaminB6Mg * factor).toStringAsFixed(2)),
      calcium: double.parse((calciumMg * factor).toStringAsFixed(1)),
      iron: double.parse((ironMg * factor).toStringAsFixed(1)),
      potassium: double.parse((potassiumMg * factor).toStringAsFixed(1)),
      magnesium: double.parse((magnesiumMg * factor).toStringAsFixed(1)),
      sodium: double.parse((sodiumMg * factor).toStringAsFixed(1)),
      zinc: double.parse((zincMg * factor).toStringAsFixed(1)),
    );
  }
}

class FoodCategoryMeta {
  final String id;
  final String name;
  final String country;
  final String flag;
  final int count;
  final String description;
  final String asset;

  const FoodCategoryMeta({
    required this.id,
    required this.name,
    required this.country,
    required this.flag,
    required this.count,
    required this.description,
    required this.asset,
  });

  factory FoodCategoryMeta.fromJson(Map<String, dynamic> json) => FoodCategoryMeta(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        country: json['country'] as String? ?? '',
        flag: json['flag'] as String? ?? '🍽️',
        count: (json['count'] as num?)?.toInt() ?? 0,
        description: json['description'] as String? ?? '',
        asset: json['asset'] as String? ?? '',
      );
}

class CountrySearchHit {
  final FoodNutritionRecord record;
  final double score;

  const CountrySearchHit(this.record, this.score);
}

class _DecodedTsvPayload {
  final List<String> lines;
  final List<String> lowerNames;
  const _DecodedTsvPayload(this.lines, this.lowerNames);
}

/// Top-level isolate worker: decompresses `.tsv.gz` and indexes lowercase names off the UI thread.
_DecodedTsvPayload _decodeTsvGzBytes(Uint8List gzBytes) {
  final rawBytes = gzip.decode(gzBytes);
  final text = utf8.decode(rawBytes, allowMalformed: true);
  final rawLines = text.split('\n');
  final lines = <String>[];
  final lowerNames = <String>[];
  for (final line in rawLines) {
    if (line.isEmpty) continue;
    final tab = line.indexOf('\t');
    if (tab <= 0) continue;
    lines.add(line);
    lowerNames.add(line.substring(0, tab).toLowerCase());
  }
  return _DecodedTsvPayload(lines, lowerNames);
}

class FoodNutritionDatabase {
  static final FoodNutritionDatabase _instance = FoodNutritionDatabase._internal();
  factory FoodNutritionDatabase() => _instance;
  FoodNutritionDatabase._internal();

  final List<FoodNutritionRecord> _records = [];
  final Map<String, FoodNutritionRecord> _exactIndex = {};
  final List<FoodCategoryMeta> _categories = [];
  final Set<String> _loadedCategoryIds = {};
  final Map<String, _DecodedTsvPayload> _countryTables = {};
  final ValueNotifier<int> indexedCountNotifier = ValueNotifier<int>(0);
  Future<void>? _loadAllFuture;
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;
  int get count => _records.length;
  List<FoodNutritionRecord> get records => List.unmodifiable(_records);
  List<FoodCategoryMeta> get categories => List.unmodifiable(_categories);
  Set<String> get loadedCategoryIds => Set.unmodifiable(_loadedCategoryIds);
  int get loadedCountryCount =>
      _countryTables.values.fold(0, (sum, t) => sum + t.lines.length);
  int get totalDatabaseCount {
    final metaTotal = _categories.fold(0, (sum, c) => sum + c.count);
    return metaTotal > _records.length ? metaTotal : _records.length;
  }

  bool isCategoryLoaded(String categoryId) => _loadedCategoryIds.contains(categoryId);

  /// Load database from bundled JSON asset (fast boot) + category metadata
  Future<void> init() async {
    if (_isLoaded) return;
    try {
      // 1. Instant boot: Load curated primary database
      final jsonString = await rootBundle.loadString('assets/food_nutrition_db.json');
      final List<dynamic> list = json.decode(jsonString);
      _records.clear();
      _exactIndex.clear();

      for (final item in list) {
        if (item is Map<String, dynamic>) {
          final record = FoodNutritionRecord.fromJson(item);
          _records.add(record);
          _indexRecord(record);
        }
      }
      _isLoaded = true;
      indexedCountNotifier.value = _records.length;

      // 2. Load categories metadata
      await loadCategoriesMeta();
    } catch (e) {
      // Fallback if asset loading fails or in test environments
      _isLoaded = false;
    }
  }

  /// Load categories metadata from assets/food_data/categories_meta.json
  Future<void> loadCategoriesMeta() async {
    try {
      final metaStr = await rootBundle.loadString('assets/food_data/categories_meta.json');
      final List<dynamic> metaList = json.decode(metaStr);
      _categories.clear();
      for (final m in metaList) {
        if (m is Map<String, dynamic>) {
          _categories.add(FoodCategoryMeta.fromJson(m));
        }
      }
    } catch (_) {}
  }

  /// Dynamically loads a country category from compressed `.tsv.gz` off the UI thread.
  Future<bool> loadCategory(String categoryId) async {
    if (_loadedCategoryIds.contains(categoryId)) return true;

    final gzPath = 'assets/food_data/$categoryId.tsv.gz';
    try {
      final byteData = await rootBundle.load(gzPath);
      final bytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
      final payload = await compute(_decodeTsvGzBytes, bytes);
      _countryTables[categoryId] = payload;
      _loadedCategoryIds.add(categoryId);
      indexedCountNotifier.value = loadedCountryCount > 0 ? loadedCountryCount : _records.length;
      return true;
    } catch (_) {
      // Legacy JSON asset fallback
      try {
        final jsonStr = await rootBundle.loadString('assets/food_data/$categoryId.json');
        final List<dynamic> list = json.decode(jsonStr);
        final lines = <String>[];
        final lowerNames = <String>[];
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            final rec = FoodNutritionRecord.fromJson(item);
            final line =
                '${rec.name}\t${rec.region}\t${rec.diet}\t${rec.mealType}\t${rec.servingUnit}\t${rec.servingWeightG}\t${rec.caloriesPer100g}\t${rec.proteinG}\t${rec.carbsG}\t${rec.fatsG}\t${rec.fiberG}\t${rec.healthyScore}\t${rec.vitaminAUg}\t${rec.vitaminCMg}\t${rec.vitaminB6Mg}\t${rec.calciumMg}\t${rec.ironMg}\t${rec.potassiumMg}\t${rec.magnesiumMg}\t${rec.sodiumMg}\t${rec.zincMg}';
            lines.add(line);
            lowerNames.add(rec.name.toLowerCase().trim());
          }
        }
        _countryTables[categoryId] = _DecodedTsvPayload(lines, lowerNames);
        _loadedCategoryIds.add(categoryId);
        indexedCountNotifier.value = loadedCountryCount > 0 ? loadedCountryCount : _records.length;
        return true;
      } catch (_) {
        return false;
      }
    }
  }

  /// Loads all country categories sequentially in background isolates (idempotent).
  Future<void> loadAllCategories() {
    _loadAllFuture ??= _runLoadAllCategories();
    return _loadAllFuture!;
  }

  Future<void> _runLoadAllCategories() async {
    if (_categories.isEmpty) {
      await loadCategoriesMeta();
    }
    for (final cat in _categories) {
      await loadCategory(cat.id);
    }
  }

  /// Fast zero-allocation search across loaded country TSV tables.
  /// Only parses matching lines into [FoodNutritionRecord].
  List<CountrySearchHit> searchCountryTables(
    String qLower,
    List<String> qTokens, {
    String? categoryFilter,
    int maxCandidates = 60,
  }) {
    if (_countryTables.isEmpty || qLower.isEmpty) return const [];

    final cat = (categoryFilter ?? 'all').toLowerCase().trim();
    final isDietVeg = cat == 'veg';
    final isDietNonVeg = cat == 'non-veg' || cat == 'nonveg';
    final isRiceFilter = cat == 'rice dishes' || cat == 'rice';

    Iterable<MapEntry<String, _DecodedTsvPayload>> tablesToScan;
    if (cat == 'all' || isDietVeg || isDietNonVeg || isRiceFilter) {
      tablesToScan = _countryTables.entries;
    } else if (cat == 'indian' || cat == 'india') {
      tablesToScan = _countryTables.entries.where((e) => e.key == 'india');
    } else if (cat == 'usa' || cat == 'united states') {
      tablesToScan = _countryTables.entries.where((e) => e.key == 'usa');
    } else if (cat == 'uk' || cat == 'united kingdom') {
      tablesToScan = _countryTables.entries.where((e) => e.key == 'uk');
    } else {
      tablesToScan = _countryTables.entries.where((e) => e.key == cat);
    }

    // Collect top (score, line) pairs without allocating FoodNutritionRecord inside the 655k loop
    final candidates = <_ScoredLine>[];
    final multiToken = qTokens.length > 1;

    for (final entry in tablesToScan) {
      final isIndia = entry.key == 'india';
      final lines = entry.value.lines;
      final names = entry.value.lowerNames;
      final len = names.length;

      for (int i = 0; i < len; i++) {
        final name = names[i];
        if (isRiceFilter && !name.contains('rice') && !name.contains('biryani')) {
          continue;
        }

        double score = 0;
        if (name == qLower) {
          score = 98.0;
        } else if (name.startsWith('$qLower ') || name.startsWith('$qLower,')) {
          score = 90.0;
        } else if (name.contains(qLower)) {
          final ratio = qLower.length / name.length;
          score = 72.0 + 15.0 * (ratio > 1.0 ? 1.0 : ratio);
        } else if (multiToken) {
          bool allMatch = true;
          for (int k = 0; k < qTokens.length; k++) {
            if (!name.contains(qTokens[k])) {
              allMatch = false;
              break;
            }
          }
          if (allMatch) {
            score = 68.0;
          }
        }

        if (score <= 0) continue;

        final line = lines[i];
        if (isDietVeg || isDietNonVeg) {
          final lowerLine = line.toLowerCase();
          if (isDietVeg && !lowerLine.contains('\tveg\t')) continue;
          if (isDietNonVeg && !lowerLine.contains('\tnon-veg\t') && !lowerLine.contains('\tnon veg\t')) {
            continue;
          }
        }

        if (isIndia) score += 2.0; // slight preference for Indian/local entries on ties
        candidates.add(_ScoredLine(score, line));

        // Periodically trim excess low-score tail so memory stays tiny
        if (candidates.length >= 600) {
          candidates.sort((a, b) => b.score.compareTo(a.score));
          candidates.removeRange(maxCandidates, candidates.length);
        }
      }
    }

    if (candidates.isEmpty) return const [];
    candidates.sort((a, b) => b.score.compareTo(a.score));
    final top = candidates.take(maxCandidates);
    return top
        .map((c) => CountrySearchHit(FoodNutritionRecord.fromTsvLine(c.line), c.score))
        .toList();
  }

  /// Initialize directly from JSON string (helpful for testing)
  void initWithJsonString(String jsonString) {
    final List<dynamic> list = json.decode(jsonString);
    _records.clear();
    _exactIndex.clear();
    _countryTables.clear();
    _loadedCategoryIds.clear();
    _loadAllFuture = null;
    for (final item in list) {
      if (item is Map<String, dynamic>) {
        final record = FoodNutritionRecord.fromJson(item);
        _records.add(record);
        _indexRecord(record);
      }
    }
    _isLoaded = true;
    indexedCountNotifier.value = _records.length;
  }

  void _indexRecord(FoodNutritionRecord record) {
    final rawKey = record.name.toLowerCase().trim();
    _exactIndex[rawKey] = record;

    // Index alias without parentheses: "Spinach (Palak)" -> "spinach"
    if (rawKey.contains('(')) {
      final clean = rawKey.split('(').first.trim();
      if (clean.isNotEmpty && !_exactIndex.containsKey(clean)) {
        _exactIndex[clean] = record;
      }
      final match = RegExp(r'\(([^)]+)\)').firstMatch(rawKey);
      if (match != null) {
        final inside = match.group(1)!.trim();
        if (inside.isNotEmpty && !_exactIndex.containsKey(inside)) {
          _exactIndex[inside] = record;
        }
      }
    }

    // Index alias with slashes: "Capsicum / Bell Pepper" -> "capsicum", "bell pepper"
    if (rawKey.contains('/')) {
      final parts = rawKey.split('/');
      for (final part in parts) {
        final p = part.trim();
        if (p.isNotEmpty && !_exactIndex.containsKey(p)) {
          _exactIndex[p] = record;
        }
      }
    }
  }

  /// Best match lookup (exact, normalized, or fuzzy substring across primary + country datasets)
  FoodNutritionRecord? findMatch(String query) {
    if (query.isEmpty) return null;
    final q = query.toLowerCase().trim();

    // 1. Exact match in curated index (including clean aliases)
    if (_exactIndex.containsKey(q)) {
      return _exactIndex[q];
    }

    // Normalized plural strip (e.g. "tomatoes" -> "tomato", "apples" -> "apple")
    if (q.endsWith('es') && q.length > 4) {
      final root = q.substring(0, q.length - 2);
      if (_exactIndex.containsKey(root)) {
        return _exactIndex[root];
      }
    }
    if (q.endsWith('s') && q.length > 3) {
      final singular = q.substring(0, q.length - 1);
      if (_exactIndex.containsKey(singular)) {
        return _exactIndex[singular];
      }
    }

    // 2. Exact word prefix / boundary match in curated index
    for (final entry in _exactIndex.entries) {
      if (entry.key.startsWith('$q ') || q.startsWith('${entry.key} ')) {
        return entry.value;
      }
    }

    // 3. Keyword token overlap in curated records
    final qTokens = q.split(RegExp(r'\s+')).where((t) => t.length > 2).toSet();
    FoodNutritionRecord? bestRecord;
    int maxMatches = 0;

    for (final record in _records) {
      final rTokens = record.name.toLowerCase().split(RegExp(r'[\s,/()]+')).toSet();
      final common = qTokens.intersection(rTokens).length;
      if (common > maxMatches) {
        maxMatches = common;
        bestRecord = record;
      }
    }

    if (maxMatches > 0) return bestRecord;

    // 4. Substring search fallback in curated index
    for (final entry in _exactIndex.entries) {
      if (entry.key.contains(q) || q.contains(entry.key)) {
        return entry.value;
      }
    }

    // 5. Fallback into loaded multi-country tables (USA, India, UK, EU, Japan, etc.)
    if (_countryTables.isNotEmpty) {
      final hits = searchCountryTables(q, qTokens.toList(), maxCandidates: 5);
      if (hits.isNotEmpty) {
        return hits.first.record;
      }
    }

    return null;
  }
}

class _ScoredLine {
  final double score;
  final String line;
  const _ScoredLine(this.score, this.line);
}
