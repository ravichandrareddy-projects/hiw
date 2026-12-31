import 'package:flutter_test/flutter_test.dart';
import 'package:hiw/core/local_log_store.dart';

void main() {
  late InMemoryLocalLogBackend backend;
  late LocalLogStore store;

  setUp(() {
    backend = InMemoryLocalLogBackend();
    store = LocalLogStore()..useBackendForTesting(backend);
  });

  group('LocalLogStore atomic bundle & reward ledger (Phase 2)', () {
    test('combined foods + water commit atomically with single reward & exact undo', () async {
      final today = LocalLogStore.todayKey();
      const opId = 'bundle_1';
      final items = [
        {'name': 'Rice', 'calories': 200, 'protein': 4.0, 'carbs': 45.0, 'fats': 0.5, 'fiber': 0.6},
        {'name': 'Chicken', 'calories': 165, 'protein': 31.0, 'carbs': 0.0, 'fats': 3.6, 'fiber': 0.0},
        {'name': 'Curd', 'calories': 61, 'protein': 3.5, 'carbs': 4.7, 'fats': 3.3, 'fiber': 0.0},
        {'name': 'Banana', 'calories': 105, 'protein': 1.3, 'carbs': 27.0, 'fats': 0.4, 'fiber': 3.1},
      ];

      final r1 = await store.commitBundle(
        opId: opId,
        localDate: today,
        mealType: 'lunch',
        source: 'widget_voice',
        items: items,
        waterMl: 500,
      );
      final r2 = await store.commitBundle(
        opId: opId,
        localDate: today,
        mealType: 'lunch',
        source: 'widget_voice',
        items: items,
        waterMl: 500,
      );

      expect(r1.applied, isTrue);
      expect(r1.xpDelta, 12); // 1 meal (10) + 1 water reward (2)
      expect(r2.applied, isFalse);
      expect(r2.alreadyApplied, isTrue);

      var sum = await store.getTodaySummary(date: today);
      expect(sum['mealCount'], 1);
      expect(sum['eatenKcal'], 531);
      expect(sum['proteinG'], 39.8);
      expect(sum['fiberG'], 3.7);
      expect(sum['waterMl'], 500);

      final undone = await store.undoOperation(opId);
      expect(undone.undone, isTrue);
      expect(undone.reversedXpDelta, 12);

      sum = await store.getTodaySummary(date: today);
      expect(sum['mealCount'], 0);
      expect(sum['eatenKcal'], 0);
      expect(sum['waterMl'], 0);
    });

    test('database write failure rolls back entire bundle cleanly', () async {
      final today = LocalLogStore.todayKey();
      backend.failNextWrite = true;
      await expectLater(
        () => store.commitBundle(
          opId: 'fail_op',
          localDate: today,
          mealType: 'dinner',
          source: 'app_voice',
          items: const [
            {'name': 'Egg', 'calories': 78, 'protein': 6.3},
          ],
          waterMl: 250,
        ),
        throwsStateError,
      );
      final sum = await store.getTodaySummary(date: today);
      expect(sum['eatenKcal'], 0);
      expect(sum['waterMl'], 0);
    });

    test('water ml logging succeeds past stamina cooldown/cap', () async {
      final today = LocalLogStore.todayKey();
      for (int i = 0; i < 20; i++) {
        await store.commitWater(
          opId: 'w_$i',
          localDate: today,
          volumeMl: 250,
          source: 'widget_quick_water',
        );
      }
      final summary = await store.getTodaySummary(date: today);
      expect(summary['waterMl'], 5000);
      expect(summary['mealCount'], 0);
    });

    test('midnight rollover keeps yesterday isolated from today', () async {
      await store.commitMeal(
        opId: 'y_1',
        localDate: '2026-12-30',
        mealType: 'dinner',
        source: 'widget_voice',
        items: const [
          {'name': 'Boiled Egg', 'calories': 155, 'protein': 12.6},
        ],
      );
      expect((await store.getTodaySummary(date: '2026-12-31'))['eatenKcal'], 0);
      expect((await store.getTodaySummary(date: '2026-12-30'))['eatenKcal'], 155);
    });
  });
}
