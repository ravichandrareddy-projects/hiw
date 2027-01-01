import 'package:flutter_test/flutter_test.dart';
import 'package:hiw/core/fitness/activity_parser.dart';
import 'package:hiw/core/fitness/fitness_store.dart';

void main() {
  group('ActivityParser', () {
    test('parses PRD mixed walking and push-ups example', () {
      final result = ActivityParser.parse(
        'I walked 30 minutes and did three sets of 15 push-ups',
      );
      expect(result.length, 2);

      expect(result[0].type, FitnessActivityType.walking);
      expect(result[0].durationMin, 30);
      expect(result[0].needsClarification, isFalse);

      expect(result[1].type, FitnessActivityType.strength);
      expect(result[1].title.toLowerCase(), contains('push'));
      expect(result[1].sets.length, 3);
      expect(result[1].sets.every((s) => s.reps == 15), isTrue);
    });

    test('parses distance in km and asks for missing duration when absent', () {
      final ran = ActivityParser.parse('ran 5 km');
      expect(ran.length, 1);
      expect(ran[0].type, FitnessActivityType.running);
      expect(ran[0].distanceKm, closeTo(5.0, 0.001));
      expect(ran[0].needsClarification, isFalse);

      final vague = ActivityParser.parse('went cycling');
      expect(vague.length, 1);
      expect(vague[0].needsClarification, isTrue);
    });

    test('parses half an hour yoga and strength load', () {
      final out = ActivityParser.parse(
        'half an hour yoga and 4 sets of 10 squats at 60 kg',
      );
      expect(out.length, 2);
      expect(out[0].type, FitnessActivityType.yoga);
      expect(out[0].durationMin, 30);
      expect(out[1].sets.length, 4);
      expect(out[1].sets.first.weightKg, 60.0);
    });
  });

  group('FitnessStore calculations', () {
    test('computes 7-day rolling average solely from available raw entries', () {
      final base = DateTime(2026, 12, 1);
      final entries = [
        WeightEntry(id: '1', localDate: '2026-12-01', weightKg: 72.0, loggedAt: base),
        WeightEntry(id: '2', localDate: '2026-12-03', weightKg: 71.0, loggedAt: base.add(const Duration(days: 2))),
        WeightEntry(id: '3', localDate: '2026-12-05', weightKg: 70.0, loggedAt: base.add(const Duration(days: 4))),
      ];
      final avg = FitnessStore().sevenDayAverage(entries);
      expect(avg['2026-12-01'], closeTo(72.0, 0.01));
      expect(avg['2026-12-03'], closeTo(71.5, 0.01));
      expect(avg['2026-12-05'], closeTo(71.0, 0.01));
    });
  });
}
