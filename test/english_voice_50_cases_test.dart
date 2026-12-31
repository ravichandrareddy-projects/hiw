import 'package:flutter_test/flutter_test.dart';
import 'package:hiw/core/food_item.dart';
import 'package:hiw/core/voice/meal_draft_parser.dart';

/// 55 realistic English meal & hydration test sentences (Phase 8).
void main() {
  final fixedNow = DateTime(2026, 12, 31, 13, 0);

  final cases = <String>[
    'I ate rice with 25 grams of chicken, 100 grams of curd, a banana and drank 500 ml of water.',
    '2 boiled eggs and 1 toast for breakfast.',
    'Half a litre of water.',
    'One and a half litres of water.',
    'Two glasses of water.',
    'One bottle of water.',
    'Quarter litre of water.',
    '3 idlies and 1 dosai for morning breakfast.',
    '2 chapathis with 1 bowl dal.',
    '1 plate chicken biriyani and 250 ml water.',
    '100 grams of paneer and 2 rotis for dinner.',
    '150g grilled chicken with salad.',
    '200 grams of oats with 250 ml milk.',
    'Yesterday at dinner I had 2 boiled eggs and 1 toast.',
    'Yesterday breakfast 2 idli and 1 coffee.',
    '1 apple and 1 banana as evening snack.',
    'Half a plate rice and 100g curd.',
    'One and a half bowls of dal.',
    'Two and a half pieces of roti.',
    'One point five litres of water.',
    'Zero point five kg chicken.',
    '100 grammes of dahi.',
    '2 boild eggs and 1 omlet.',
    '1 scoop protein shake with 300 ml milk.',
    '28g almonds and 1 tbsp peanut butter.',
    '150g grilled fish and salad.',
    '1 cup milk tea and 2 toast.',
    '1 coffee and 1 banana.',
    'A dozen boiled eggs.',
    'Couple of bananas.',
    'Three quarters bowl oats.',
    '500 ml water.',
    '1 litre of water.',
    '250 ml water.',
    '2.5 glasses of water.',
    '200g brown rice and 100g chicken curry.',
    '2 dosas and 1 cup coffee.',
    '3 idli with 100g curd.',
    '150 grams of chicken breast.',
    '100 grams of yoghurt.',
    '1 unicorn smoothie.',
    '1 dragonfruit galaxy bowl.',
    '50g roasted almonds.',
    '1 slice bread and 1 tbsp peanut butter.',
    '250g paneer for lunch.',
    '1 bowl rice and 200 ml water.',
    '1 egg omelette and 2 toast.',
    '1 plate salad and 1 apple.',
    '100g chicken, 200g rice and 500 ml water.',
    '200 ml coffee.',
    '1 cup chai.',
    'Half banana.',
    'Quarter plate biryani.',
    '2 phulkas and 100g paneer.',
    'I drank 750 ml of water.',
  ];

  group('55 realistic English voice sentences (Phase 8)', () {
    test('has at least 50 cases and parses every sentence under 1000 ms', () {
      expect(cases.length, greaterThanOrEqualTo(50));
      final sw = Stopwatch()..start();
      for (final sentence in cases) {
        final d = MealDraftParser.parse(sentence, now: fixedNow);
        expect(d.isEmpty, isFalse, reason: 'Empty parse for: $sentence');
        expect(d.opId, isNotEmpty, reason: 'Missing stable opId for: $sentence');
      }
      sw.stop();
      expect(sw.elapsedMilliseconds, lessThan(1000));
    });

    test('primary PRD example parses 4 foods, flags rice qty, separates 500 ml water', () {
      final d = MealDraftParser.parse(cases.first, now: fixedNow);
      expect(d.foods.length, 4);
      expect(d.foods.firstWhere((f) => f.name.toLowerCase().contains('rice')).needsQuantity, isTrue);
      expect(d.foods.firstWhere((f) => f.name.toLowerCase().contains('chicken')).weightG, 25);
      expect(d.foods.firstWhere((f) => f.name.toLowerCase().contains('curd')).weightG, 100);
      expect(d.foods.firstWhere((f) => f.name.toLowerCase().contains('banana')).qty, 1.0);
      expect(d.totalWaterMl, 500);
    });

    test('Indian English spellings and compound fractions normalize accurately', () {
      final idli = MealDraftParser.parse('3 idlies and 1 dosai for morning breakfast.', now: fixedNow);
      expect(idli.mealType, MealType.breakfast);
      expect(idli.foods.length, 2);

      final half = MealDraftParser.parse('One and a half litres of water.', now: fixedNow);
      expect(half.totalWaterMl, 1500);

      final dec = MealDraftParser.parse('One point five litres of water.', now: fixedNow);
      expect(dec.totalWaterMl, 1500);

      final dozen = MealDraftParser.parse('A dozen boiled eggs.', now: fixedNow);
      expect(dozen.foods.first.qty, 12.0);
    });

    test('unknown foods are preserved and block silent confirmation', () {
      final d = MealDraftParser.parse('1 unicorn smoothie.', now: fixedNow);
      expect(d.hasUnmatched, isTrue);
      expect(d.foods.first.calories, 0);
    });

    test('corrections mutate existing line and keep the same stable opId', () {
      final d1 = MealDraftParser.parse('1 banana and 100g curd', now: fixedNow);
      final d2 = MealDraftParser.parse('Actually make that 2 bananas', existing: d1, now: fixedNow);
      expect(d2.opId, d1.opId);
      expect(d2.foods.length, 2);
      expect(d2.foods.firstWhere((f) => f.name.toLowerCase().contains('banana')).qty, 2.0);
    });
  });
}
