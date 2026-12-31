import 'package:flutter_test/flutter_test.dart';
import 'package:hiw/core/food_item.dart';
import 'package:hiw/core/voice/meal_draft_parser.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 31, 13, 0);

  group('English MealDraftParser (PRD §3 V1)', () {
    test('parses multi-item meal with water separately and flags missing rice qty', () {
      final draft = MealDraftParser.parse(
        'Rice with 25 grams of chicken, 100 grams of curd and a banana. I drank 500 ml of water.',
        now: fixedNow,
      );

      expect(draft.foods.length, 4);
      final rice = draft.foods.firstWhere((f) => f.name.toLowerCase().contains('rice'));
      final chicken = draft.foods.firstWhere((f) => f.name.toLowerCase().contains('chicken'));
      final curd = draft.foods.firstWhere((f) => f.name.toLowerCase().contains('curd'));
      final banana = draft.foods.firstWhere((f) => f.name.toLowerCase().contains('banana'));

      expect(rice.needsQuantity, isTrue);
      expect(chicken.weightG, 25);
      expect(curd.weightG, 100);
      expect(banana.qty, 1.0);
      expect(draft.totalWaterMl, 500);
    });

    test('applies in-draft correction without duplicating item', () {
      final initial = MealDraftParser.parse(
        '1 banana and 100 grams of curd',
        now: fixedNow,
      );
      final corrected = MealDraftParser.parse(
        'Actually, make that two bananas.',
        existing: initial,
        now: fixedNow,
      );

      expect(corrected.foods.length, 2);
      final banana = corrected.foods.firstWhere((f) => f.name.toLowerCase().contains('banana'));
      expect(banana.qty, 2.0);
    });

    test('parses hydration-only phrase with zero meal items', () {
      final draft = MealDraftParser.parse('Half a litre of water.', now: fixedNow);
      expect(draft.foods, isEmpty);
      expect(draft.totalWaterMl, 500);
      expect(draft.totalCalories, 0);
    });

    test('resolves backdated yesterday dinner', () {
      final draft = MealDraftParser.parse(
        'Yesterday at dinner I had 2 boiled eggs and 1 toast.',
        now: fixedNow,
      );
      expect(draft.dateLabel, 'Yesterday');
      expect(draft.localDateKey, '2026-12-30');
      expect(draft.mealType, MealType.dinner);
      expect(draft.foods.length, 2);
    });

    test('preserves unmatched items instead of silently dropping them', () {
      final draft = MealDraftParser.parse('1 unicorn smoothie', now: fixedNow);
      expect(draft.foods.length, 1);
      expect(draft.foods.first.unmatched, isTrue);
    });

    test('handles remove correction command', () {
      final initial = MealDraftParser.parse(
        '100 grams of curd and 2 bananas',
        now: fixedNow,
      );
      final updated = MealDraftParser.parse(
        'Remove curd',
        existing: initial,
        now: fixedNow,
      );
      expect(updated.foods.length, 1);
      expect(updated.foods.first.name.toLowerCase(), contains('banana'));
    });

    test('does not let multi-word baseId collide during correction', () {
      final initial = MealDraftParser.parse(
        '1 chicken biryani and 100 grams of chicken curry',
        now: fixedNow,
      );
      final updated = MealDraftParser.parse(
        'Change chicken curry to 200 grams',
        existing: initial,
        now: fixedNow,
      );
      expect(updated.foods.length, 2);
      final curry = updated.foods.firstWhere((f) => f.name.toLowerCase().contains('curry'));
      expect(curry.weightG, 200);
    });
  });
}
