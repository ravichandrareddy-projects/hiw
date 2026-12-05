// lib/core/food_search_service.dart
// DB-first search: canonical name + regional aliases + fuzzy matching.
// No duplicate Food records for spelling variations.
import 'food_nutrition_database.dart';

class FoodSearchHit {
  final FoodNutritionRecord record;
  final double score; // 0..100
  final String? matchedAlias;
  const FoodSearchHit({
    required this.record,
    required this.score,
    this.matchedAlias,
  });
}

/// Regional / alternate spellings → canonical-ish keys.
/// Values are matched against normalized DB names; add more over time.
const Map<String, List<String>> kFoodAliases = {
  'pesarattu': ['pesara dosa', 'pesarattu', 'moong dal dosa', 'green gram dosa'],
  'masala dosa': ['masala dosa', 'mysore dosa', 'plain dosa', 'dosa'],
  'idli': ['idli', 'idly', 'idle'],
  'chicken biryani': ['chicken biryani', 'biryani', 'chicken biriyani', 'biriyani'],
  'hyderabadi biryani': ['hyderabadi biryani', 'hyderabadi biriyani'],
  'mutton biryani': ['mutton biryani', 'mutton biriyani'],
  'veg biryani': ['veg biryani', 'vegetable biryani', 'veg biriyani'],
  'egg biryani': ['egg biryani', 'egg biriyani'],
  'paneer biryani': ['paneer biryani'],
  'roti': ['roti', 'chapati', 'chapathi', 'phulka'],
  'boiled egg': ['boiled egg', 'boil egg', 'boild egg'],
  'noodles': ['noodles', 'noodils', 'noodle'],
  'mango pickle': ['mango pickle', 'mangopickle', 'mango pickle'],
  'gulab jamun': ['gulab jamun', 'gulabjamun'],
  'sambar': ['sambar', 'sambhar'],

  // Fruits
  'apple': ['apple', 'apples', 'red apple', 'green apple', 'fresh apple'],
  'apple slices': ['apple slices', 'apple slice', 'sliced apple', 'cut apple'],
  'banana': ['banana', 'bananas', 'kela', 'ripe banana', 'banana fruit'],
  'banana slices': ['banana slices', 'banana slice', 'cut banana'],
  'watermelon': ['watermelon', 'water melon', 'tarbooj', 'tarbuj'],
  'watermelon slices': ['watermelon slices', 'watermelon slice', 'watermelon wedge', 'tarbooj slice'],
  'orange': ['orange', 'oranges', 'santra', 'narangi', 'mandarin'],
  'orange slices': ['orange slices', 'orange segments', 'cut orange'],
  'mango': ['mango', 'mangoes', 'aam', 'alphonso', 'ripe mango'],
  'mango slices': ['mango slices', 'mango slice', 'cut mango'],
  'papaya': ['papaya', 'papayas', 'papita'],
  'papaya slices': ['papaya slices', 'cut papaya', 'diced papaya'],
  'pineapple': ['pineapple', 'pineapples', 'ananas'],
  'pineapple slices': ['pineapple slices', 'pineapple rings'],
  'guava': ['guava', 'amrud', 'peru'],
  'grapes': ['grapes', 'grape', 'angoor', 'green grapes', 'black grapes'],
  'strawberries': ['strawberries', 'strawberry'],
  'blueberries': ['blueberries', 'blueberry'],
  'pomegranate': ['pomegranate', 'anar', 'anar dana', 'pomegranate arils'],
  'kiwi': ['kiwi', 'kiwifruit'],
  'dragon fruit': ['dragon fruit', 'pitaya'],
  'avocado': ['avocado', 'butter fruit'],
  'muskmelon': ['muskmelon', 'cantaloupe', 'kharbooja'],

  // Vegetables
  'cucumber': ['cucumber', 'cucumbers', 'kheera', 'kakdi'],
  'cucumber slices': ['cucumber slices', 'cucumber slice', 'sliced cucumber', 'kheera slices'],
  'carrot': ['carrot', 'carrots', 'gajar'],
  'carrot slices': ['carrot slices', 'carrot rounds', 'sliced carrot', 'gajar slices', 'carrot sticks'],
  'tomato': ['tomato', 'tomatoes', 'tamatar'],
  'tomato slices': ['tomato slices', 'sliced tomato', 'tamatar slice'],
  'onion': ['onion', 'onions', 'pyaz', 'kanda'],
  'onion slices': ['onion slices', 'onion rings', 'sliced onion', 'pyaz rings'],
  'spinach': ['spinach', 'palak', 'keerai', 'steamed spinach'],
  'broccoli': ['broccoli', 'brocoli', 'steamed broccoli', 'broccoli florets'],
  'cauliflower': ['cauliflower', 'gobi', 'phool gobi', 'cauliflower florets'],
  'cabbage': ['cabbage', 'patta gobi', 'bandha gobi'],
  'capsicum': ['capsicum', 'bell pepper', 'shimla mirch', 'capsicum slices'],
  'beetroot': ['beetroot', 'beet root', 'chukandar', 'beetroot slices'],
  'radish': ['radish', 'mooli', 'radish slices'],
  'sweet potato': ['sweet potato', 'shakarkandi', 'sweet potatoes'],
  'potato': ['potato', 'potatoes', 'aloo', 'boiled potato'],
  'green peas': ['green peas', 'peas', 'matar', 'steamed peas'],
  'sweet corn': ['sweet corn', 'corn', 'bhutta', 'boiled corn', 'corn on the cob'],
  'bhindi': ['bhindi', 'okra', 'ladies finger', 'ladyfinger'],
  'lauki': ['lauki', 'bottle gourd', 'doodhi', 'ghia'],
  'karela': ['karela', 'bitter gourd'],
  'mushrooms': ['mushrooms', 'mushroom', 'khumb'],

  // Leafy Greens (Saag & Keerai)
  'amaranth leaves': ['amaranth leaves', 'thotakura', 'chaulai', 'chaulai saag', 'amaranth'],
  'thotakura': ['thotakura', 'thotakura vepudu', 'thotakura kura'],
  'moringa leaves': ['moringa leaves', 'munagaku', 'drumstick leaves', 'murungai keerai', 'moringa'],
  'gongura': ['gongura', 'sorrel leaves', 'ambadi', 'pitwaa'],
  'methi': ['methi', 'fenugreek leaves', 'methi leaves', 'fresh methi'],
  'sarson ka saag': ['sarson ka saag', 'sarson saag', 'sarson da saag', 'mustard greens'],
  'bathua': ['bathua', 'bathua saag', 'bathua leaves'],
  'curry leaves': ['curry leaves', 'karivepaku', 'kadi patta', 'karipatta'],
  'coriander': ['coriander', 'cilantro', 'dhania', 'dhania patta', 'kothmir', 'kothimeera'],
  'mint': ['mint', 'pudina', 'mint leaves', 'pudina leaves'],
  'malabar spinach': ['malabar spinach', 'bachali kura', 'pui saag', 'poi saag'],
  'kale': ['kale', 'kale leaves'],

  // Curries, Dals & Stews
  'dal fry': ['dal fry', 'daal fry', 'yellow dal fry', 'arhar dal fry'],
  'dal tadka': ['dal tadka', 'daal tadka', 'tadka dal'],
  'dal makhani': ['dal makhani', 'daal makhani', 'makhani dal'],
  'andhra pappu': ['andhra pappu', 'pappu', 'tomato pappu', 'mudda pappu'],
  'tomato dal': ['tomato dal', 'tamatar dal', 'tomato pappu'],
  'gongura pappu': ['gongura pappu', 'gongura dal'],
  'thotakura pappu': ['thotakura pappu', 'amaranth dal', 'thotakura dal', 'chaulai dal'],
  'tomato rasam': ['tomato rasam', 'rasam', 'charu', 'miriyala charu'],
  'kadhi': ['kadhi', 'kadhi pakora', 'punjabi kadhi', 'gujarati kadhi'],
  'paneer butter masala': ['paneer butter masala', 'paneer makhani', 'butter paneer'],
  'palak paneer': ['palak paneer', 'saag paneer'],
  'chole masala': ['chole masala', 'chole', 'chana masala', 'chholay'],
  'rajma masala': ['rajma masala', 'rajma', 'rajmah'],
  'egg curry': ['egg curry', 'anda curry', 'egg gravy'],
  'chicken curry': ['chicken curry', 'chicken gravy', 'murgh curry', 'tariwala chicken'],
  'butter chicken': ['butter chicken', 'murgh makhani'],
  'fish curry': ['fish curry', 'meen curry', 'macher jhol', 'goan fish curry'],
  'prawn curry': ['prawn curry', 'prawn masala', 'shrimp curry', 'chemmeen curry'],
  'avial': ['avial', 'aviyal'],
  'kootu': ['kootu', 'vegetable kootu', 'koottu'],

  // Fruit Salads & Custards
  'fruit custard': ['fruit custard', 'custard fruit', 'fruit salad with custard'],
  'fruit cream': ['fruit cream', 'cream fruit salad', 'malai fruit salad'],
  'sprouts fruit salad': ['sprouts fruit salad', 'sprouts salad', 'moong sprouts salad'],
  'mixed fruit salad': ['mixed fruit salad', 'fruit salad', 'fresh fruit salad'],
  'fruit chaat': ['fruit chaat', 'spicy fruit chaat', 'delhi fruit chaat'],

  // Sweets & Mithai
  'rasmalai': ['rasmalai', 'ras malai', 'rossomalai'],
  'gajar ka halwa': ['gajar ka halwa', 'gajar halwa', 'carrot halwa', 'gajrela'],
  'motichoor ladoo': ['motichoor ladoo', 'motichur laddu', 'motichoor laddu', 'boondi ladoo'],
  'soan papdi': ['soan papdi', 'son papdi', 'sohan papdi'],
  'rice kheer': ['rice kheer', 'chawal ki kheer', 'kheer', 'payesh'],
  'semiya payasam': ['semiya payasam', 'vermicelli payasam', 'semiya kheer', 'seviyan'],
  'malai kulfi': ['malai kulfi', 'kulfi', 'matka kulfi', 'pista kulfi'],
  'rabdi': ['rabdi', 'rabri', 'malai rabdi'],
  'modak': ['modak', 'ukadiche modak', 'steamed modak'],
  'kaju katli': ['kaju katli', 'kaju barfi', 'cashew burfi'],
  'mysore pak': ['mysore pak', 'ghee mysore pak', 'mysurpa'],
  'vanilla ice cream': ['vanilla ice cream', 'ice cream scoop', 'ice cream'],
  'chocolate brownie': ['chocolate brownie', 'brownie', 'fudge brownie'],

  // Hots / Namkeen (Savories)
  'madras mixture': ['madras mixture', 'mixture', 'south indian mixture', 'spicy mixture', 'chivda mixture'],
  'ribbon pakoda': ['ribbon pakoda', 'ribbon murukku', 'ola pakoda', 'nada thenkuzhal'],
  'chekkalu': ['chekkalu', 'thattai', 'nippattu', 'rice crackers'],
  'kara boondi': ['kara boondi', 'spicy boondi', 'khara boondi'],
  'potato chips': ['potato chips', 'chips', 'crisps', 'masala chips', 'lays'],
  'masala peanuts': ['masala peanuts', 'spicy peanuts', 'peanut fry', 'verukadalai'],
  'poha chivda': ['poha chivda', 'aval mixture', 'flattened rice chivda'],
  'bhakarwadi': ['bhakarwadi', 'bakarwadi', 'pune bhakarwadi'],
  'namak para': ['namak para', 'namak pare', 'nimki'],
  'murukku': ['murukku', 'chakli', 'muruku', 'thenkuzhal'],
  'banana chips': ['banana chips', 'kerala banana chips', 'nendran chips'],

  // Street Snacks & Chaat
  'sev puri': ['sev puri', 'shev puri', 'sev batata puri'],
  'aloo tikki chaat': ['aloo tikki chaat', 'tikki chaat', 'aloo tikki'],
  'dahi vada': ['dahi vada', 'dahi bhalla', 'dahi bare', 'thayir vadai'],
  'mysore bonda': ['mysore bonda', 'bonda', 'mysore bajji'],
  'punugulu': ['punugulu', 'punukulu', 'idli batter bonda'],
  'veg puff': ['veg puff', 'vegetable puff', 'curry puff', 'bakery puff'],
  'egg puff': ['egg puff', 'muttai puff', 'anda puff'],
  'veg momos': ['veg momos', 'momos', 'steamed momos', 'vegetable momos'],
  'french fries': ['french fries', 'fries', 'finger chips'],
  'vada pav': ['vada pav', 'wada pav', 'bombay burger'],
  'bhel puri': ['bhel puri', 'bhelpuri', 'sukha bhel', 'jhalmuri'],
  'pani puri': ['pani puri', 'golgappa', 'puchka', 'gupchup'],
  'samosa': ['samosa', 'samose', 'veg samosa', 'samosa pav'],
  'kachori': ['kachori', 'khasta kachori', 'pyaaz kachori', 'raj kachori'],

  // Dry Fruits & Nuts
  'almonds': ['almonds', 'almond', 'badam', 'badaam', 'soaked almonds', 'bheega badam', 'mamra badam', 'california almonds'],
  'walnuts': ['walnuts', 'walnut', 'akhrot', 'akrot', 'walnut halves', 'soaked akhrot', 'kashmiri akhrot'],
  'cashews': ['cashews', 'cashew', 'kaju', 'roasted cashews', 'kaju pieces', 'plain kaju'],
  'pistachios': ['pistachios', 'pistachio', 'pista', 'salted pista', 'roasted pistachios', 'pista kernels'],
  'raisins': ['raisins', 'raisin', 'kishmish', 'kismis', 'sultanas', 'golden raisins'],
  'black raisins': ['black raisins', 'munakka', 'kali kishmish', 'black kishmish', 'soaked munakka'],
  'dried figs': ['dried figs', 'dry figs', 'anjeer', 'sukha anjeer', 'soaked anjeer', 'fig'],
  'dates': ['dates', 'date', 'khajoor', 'khajur', 'medjool dates', 'kimia dates', 'arabian dates'],
  'dry dates': ['dry dates', 'chuhara', 'chohara', 'sukha khajoor'],
  'dried apricots': ['dried apricots', 'apricots', 'khubani', 'khumani', 'jardalu'],
  'prunes': ['prunes', 'prune', 'dried plums', 'pitted prunes'],
  'dried cranberries': ['dried cranberries', 'cranberries', 'cranberry'],
  'pine nuts': ['pine nuts', 'pine nut', 'chilgoza', 'neja'],
  'hazelnuts': ['hazelnuts', 'hazelnut', 'filbert'],
  'brazil nuts': ['brazil nuts', 'brazil nut'],
  'pecan nuts': ['pecan nuts', 'pecans', 'pecan'],
  'roasted makhana': ['roasted makhana', 'makhana', 'phool makhana', 'foxnuts', 'fox nuts', 'lotus seeds'],
  'mixed dry fruits': ['mixed dry fruits', 'dry fruits', 'trail mix', 'panch meva', 'shahi meva', 'mixed nuts'],
};

String normalizeFoodQuery(String input) {
  var s = input.toLowerCase().trim();
  s = s.replaceAll(RegExp(r'[_-]+'), ' ');
  s = s.replaceAll(RegExp(r'[^a-z0-9 ]'), '');
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  // tiny plural strip (dosas -> dosa) — keep it conservative
  s = s.split(' ').map((w) {
    if (w.length > 4 && w.endsWith('s') && !w.endsWith('ss')) {
      return w.substring(0, w.length - 1);
    }
    return w;
  }).join(' ');
  // known typo fixes
  const fixes = {
    'idly': 'idli',
    'boild egg': 'boiled egg',
    'noodil': 'noodle',
  };
  return fixes[s] ?? s;
}

int _levenshtein(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  final prev = List<int>.generate(b.length + 1, (i) => i);
  final curr = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    curr[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      curr[j] = [
        curr[j - 1] + 1,
        prev[j] + 1,
        prev[j - 1] + cost,
      ].reduce((x, y) => x < y ? x : y);
    }
    for (var j = 0; j <= b.length; j++) {
      prev[j] = curr[j];
    }
  }
  return prev[b.length];
}

class FoodSearchService {
  static final FoodSearchService _i = FoodSearchService._internal();
  factory FoodSearchService() => _i;
  FoodSearchService._internal();

  final Map<String, List<FoodSearchHit>> _cache = {};

  List<FoodSearchHit> search(String query, {int limit = 10, String? category}) {
    final q = normalizeFoodQuery(query);
    if (q.isEmpty) return const [];
    final db = FoodNutritionDatabase();
    if (!db.isLoaded) return const [];

    final catKey = (category == null || category == 'All') ? 'all' : category.toLowerCase().trim();
    final cacheKey = '${db.loadedCountryCount}|$q|$catKey';
    if (_cache.containsKey(cacheKey)) return _cache[cacheKey]!.take(limit).toList();

    final hits = <FoodSearchHit>[];
    final seenNames = <String>{};

    // Build alias reverse lookup once per query (cheap, small map)
    final aliasFor = <String, String>{};
    kFoodAliases.forEach((canonical, aliases) {
      for (final a in aliases) {
        aliasFor[normalizeFoodQuery(a)] = canonical;
      }
    });

    final isRiceFilter = catKey == 'rice dishes' || catKey == 'rice';
    final isIndiaFilter = catKey == 'indian' || catKey == 'india';
    final isUsaFilter = catKey == 'usa' || catKey == 'united states';
    final isUkFilter = catKey == 'uk' || catKey == 'united kingdom';
    final isVegFilter = catKey == 'veg';
    final isNonVegFilter = catKey == 'non-veg' || catKey == 'nonveg';

    for (final rec in db.records) {
      // Category filter check if specified
      if (catKey != 'all') {
        final reg = rec.region.toLowerCase();
        final diet = rec.diet.toLowerCase();
        final nameL = rec.name.toLowerCase();
        if (isRiceFilter) {
          if (!nameL.contains('rice') && !nameL.contains('biryani')) continue;
        } else if (isIndiaFilter) {
          if (!reg.contains('india')) continue;
        } else if (isUsaFilter) {
          if (!reg.contains('united states') && !reg.contains('usa')) continue;
        } else if (isUkFilter) {
          if (!reg.contains('united kingdom') && !reg.contains('uk')) continue;
        } else if (isVegFilter) {
          if (diet != 'veg') continue;
        } else if (isNonVegFilter) {
          if (!diet.contains('non')) continue;
        } else if (!reg.contains(catKey) && !diet.contains(catKey)) {
          continue;
        }
      }

      final name = normalizeFoodQuery(rec.name);
      double score = 0;
      String? alias;

      if (name == q) {
        score = 103; // curated primary dish boost
      } else if (aliasFor[q] != null &&
          (name == normalizeFoodQuery(aliasFor[q]!) ||
              name.contains(aliasFor[q]!))) {
        score = 99;
        alias = aliasFor[q];
      } else if (name.contains(q) || q.contains(name)) {
        // longer overlap → higher score
        final overlap = q.length < name.length ? q.length : name.length;
        final longer = q.length > name.length ? q.length : name.length;
        score = 76 + 15 * (overlap / longer);
      } else {
        // token overlap
        final qTokens = q.split(' ').where((t) => t.length > 1).toSet();
        final nTokens = name.split(' ').where((t) => t.length > 1).toSet();
        final common = qTokens.intersection(nTokens).length;
        if (common > 0) {
          score = 55 + common * 8;
        } else {
          // fuzzy: edit distance ≤ 2 on short names, ≤ 3 on long
          final dist = _levenshtein(q, name);
          final threshold = name.length > 10 ? 3 : 2;
          if (dist <= threshold && q.length > 2) {
            score = 60 - dist * 5;
          }
        }
      }

      if (score > 0) {
        hits.add(FoodSearchHit(record: rec, score: score, matchedAlias: alias));
        seenNames.add(rec.name.toLowerCase().trim());
      }
    }

    // Search expanded 655k+ multi-country index (USA, India, UK, Canada, EU, Japan, Australia)
    final qRawLower = query.toLowerCase().trim();
    final qTokens = qRawLower.split(RegExp(r'\s+')).where((t) => t.length > 1).toList();
    final countryHits = db.searchCountryTables(
      qRawLower,
      qTokens,
      categoryFilter: catKey,
      maxCandidates: limit * 3 < 60 ? 60 : limit * 3,
    );
    for (final ch in countryHits) {
      final nameKey = ch.record.name.toLowerCase().trim();
      if (seenNames.add(nameKey)) {
        hits.add(FoodSearchHit(record: ch.record, score: ch.score));
      }
    }

    hits.sort((a, b) => b.score.compareTo(a.score));
    final out = hits.take(limit).toList();
    // cache small result sets
    if (_cache.length > 60) _cache.clear();
    _cache[cacheKey] = out;
    return out;
  }

  void clearCache() => _cache.clear();
}
