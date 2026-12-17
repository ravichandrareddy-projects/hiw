// Tests for the Living Avatar lifestyle engine: state mapping must follow
// the user's real HIW logs, and indicator values must never be fabricated
// when HIW has no data. Also covers customization JSON round-trip and the
// progress window helper.
import 'dart:convert';
import 'dart:typed_data' show Endian;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hiw/avatar/living/avatar_customization_store.dart';
import 'package:hiw/avatar/living/avatar_models.dart';
import 'package:hiw/avatar/living/avatar_progress_service.dart';
import 'package:hiw/avatar/living/lifestyle_engine.dart';

LifestyleInput base({
  double? avatarEnergy = 50,
  bool hasHistory = true,
  int calories = 1200,
  int target = 2000,
  int water = 6,
  double? sleep,
  int? activity,
  int? reportedEnergy,
  int? reportedRecovery,
}) =>
    LifestyleInput(
      avatarHealth: 55,
      avatarEnergy: avatarEnergy,
      stamina: 40,
      hasAvatarHistory: hasHistory,
      caloriesToday: calories,
      calorieTarget: target,
      proteinG: 60,
      proteinTargetG: 100,
      waterTicks: water,
      sleepHours: sleep,
      activityMinutes: activity,
      reportedEnergy: reportedEnergy,
      reportedRecovery: reportedRecovery,
      checkInStreak: 0,
      checkedInToday: false,
    );

void main() {
  group('AvatarLifestyleEngine state mapping', () {
    const engine = AvatarLifestyleEngine();

    test('activity logged today (>=20 min) -> ACTIVE', () {
      expect(engine.compute(base(activity: 30)).state, LifestyleState.active);
    });

    test('very low reported recovery -> RECOVERY', () {
      expect(engine.compute(base(reportedRecovery: 1)).state,
          LifestyleState.recovery);
    });

    test('short sleep -> RECOVERY', () {
      expect(engine.compute(base(sleep: 4.5)).state, LifestyleState.recovery);
    });

    test('high energy -> HIGH ENERGY', () {
      expect(engine.compute(base(reportedEnergy: 5)).state,
          LifestyleState.highEnergy);
      expect(engine.compute(base(avatarEnergy: 88)).state,
          LifestyleState.highEnergy);
    });

    test('low energy with history -> LOW ENERGY', () {
      expect(engine.compute(base(avatarEnergy: 12)).state,
          LifestyleState.lowEnergy);
    });

    test('no data at all -> BALANCED with honest empty indicators', () {
      final r = engine.compute(base(
        avatarEnergy: 0,
        hasHistory: false,
        calories: 0,
        target: -1,
        water: 0,
      ));
      expect(r.state, LifestyleState.balanced);
      for (final ind in r.indicators) {
        expect(ind.hasData, isFalse, reason: '${ind.id} must not be fabricated');
        // Hydration legitimately reads 0/16 logged glasses; every other
        // indicator must be null rather than an invented number.
        if (ind.id == 'hydration') {
          expect(ind.value01, 0.0);
        } else {
          expect(ind.value01, isNull, reason: ind.id);
        }
      }
    });

    test('nutrition uses real calorie target', () {
      final ind = engine.compute(base(calories: 1000, target: 2000)).byId('nutrition');
      expect(ind.hasData, isTrue);
      expect(ind.value01, closeTo(0.5, 0.001));
      expect(ind.valueLabel, contains('1000'));
    });

    test('hydration reflects logged glasses', () {
      final ind = engine.compute(base(water: 8)).byId('hydration');
      expect(ind.value01, closeTo(0.5, 0.001));
      expect(ind.valueLabel, contains('8/16'));
    });
  });

  group('AvatarCustomization round-trip', () {
    test('old or unknown face selections use the lifestyle expression', () {
      expect(AvatarCustomization.fromJson({}).face, AvatarFace.auto);
      expect(AvatarCustomization.fromJson({'face': 'unknown'}).face, AvatarFace.auto);
      final selected = const AvatarCustomization().copyWith(face: AvatarFace.frustrated);
      expect(AvatarCustomization.fromJson(selected.toJson()).face, AvatarFace.frustrated);
    });
    test('every selected face and lifestyle plays on each bundled avatar', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      for (final gender in AvatarGender.values) {
        final bytes = await rootBundle.load(gender.bundledAsset);
        final length = bytes.getUint32(12, Endian.little);
        final gltf = jsonDecode(utf8.decode(bytes.buffer.asUint8List(bytes.offsetInBytes + 20, length))) as Map;
        final clips = {for (final clip in gltf['animations']) clip['name']: clip};
        final meshes = gltf['meshes'] as List;
        final morphs = meshes.expand((m) => (m['extras']?['targetNames'] as List?) ?? const []).toSet();
        for (final state in LifestyleState.values) {
          final motion = clips[state.animationCandidates.first];
          expect(motion, isNotNull);
          expect((motion['channels'] as List).any((c) => c['target']['path'] == 'weights'), isFalse);
          for (final preset in AvatarFace.values) {
            final v2 = clips[preset.v2Clip(state)];
            expect(v2, isNotNull);
            final channels = v2['channels'] as List;
            expect(channels.every((c) => c['target']['path'] == 'weights'), isTrue);
            final animatedMeshes = channels.map((c) =>
                gltf['nodes'][c['target']['node']]['name'] as String);
            expect(animatedMeshes.any((n) => n.endsWith(' Eyes')), isTrue);
            expect(animatedMeshes.any((n) => n.endsWith(' Body')), isTrue);
            final face = preset.performance(state);
            if (face.clip != null) {
              final channels = clips[face.clip]['channels'] as List;
              expect(channels, isNotEmpty);
              expect(channels.every((c) => c['target']['path'] == 'weights'), isTrue);
            } else {
              expect(morphs, contains(face.morph));
            }
          }
        }
        final blink = clips['Blink'];
        final channel = (blink['channels'] as List).firstWhere((c) =>
            (gltf['nodes'][c['target']['node']]['name'] as String).endsWith(' Body'));
        final node = gltf['nodes'][channel['target']['node']];
        final names = meshes[node['mesh']]['extras']['targetNames'] as List;
        final sampler = blink['samplers'][channel['sampler']];
        final times = gltf['accessors'][sampler['input']];
        final weights = gltf['accessors'][sampler['output']];
        int offset(Map accessor) => 28 + length +
            (gltf['bufferViews'][accessor['bufferView']]['byteOffset'] as int) +
            (accessor['byteOffset'] as int? ?? 0);
        final authored = <int,double>{};
        for (int i = 0; i < times['count']; i++) {
          final frame = (24 * bytes.getFloat32(offset(times) + 4*i, Endian.little)).round();
          final index = i*names.length + names.indexOf('Eyes_Closed');
          authored[frame] = bytes.getFloat32(offset(weights) + 4*index, Endian.little);
        }
        var previous = 0.0;
        for (int frame = 0; frame < 120; frame++) {
          previous = authored[frame] ?? previous;
          expect(gender.blinkWeightAt(frame), closeTo(previous, .00001));
        }
      }
    });
    test('json survives encode/decode', () {
      const c = AvatarCustomization(
        gender: AvatarGender.female,
        skinTone: 1,
        hairStyle: 2,
        hairColor: Color(0xFFD9B36A),
        eyeColor: Color(0xFF3E5C3A),
        clothingColor: Color(0xFF24436B),
        accessory: 2,
        heightScale: 0.95,
        buildScale: 1.1,
        quality: AvatarQuality.high,
      );
      final back = AvatarCustomization.fromJson(c.toJson());
      expect(back.gender, AvatarGender.female);
      expect(back.skinTone, 1);
      expect(back.hairStyle, 2);
      expect(back.hairColor.toARGB32(), 0xFFD9B36A);
      expect(back.eyeColor.toARGB32(), 0xFF3E5C3A);
      expect(back.clothingColor.toARGB32(), 0xFF24436B);
      expect(back.accessory, 2);
      expect(back.heightScale, closeTo(0.95, 0.0001));
      expect(back.buildScale, closeTo(1.1, 0.0001));
      expect(back.quality, AvatarQuality.high);
    });
  });

  group('AvatarCustomizationStore persistence', () {
    test('update persists and reloads', () async {
      SharedPreferences.setMockInitialValues({});
      final store = AvatarCustomizationStore();
      await store.update(store.value.copyWith(gender: AvatarGender.female,
          clothingColor: const Color(0xFF6B2D5B)));
      final fresh = AvatarCustomizationStore();
      // Singleton pattern: same underlying instance returns saved value.
      expect(fresh.value.gender, AvatarGender.female);
      expect(fresh.value.clothingColor.toARGB32(), 0xFF6B2D5B);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('livingAvatarCustomizationV1'), isNotNull);
    });
  });

  group('AvatarProgressService.window', () {
    test('keeps only snapshots inside the window', () {
      final now = DateTime.now();
      final old = AvatarDaySnapshot(
        date: AvatarProgressService.dateKey(now.subtract(const Duration(days: 40))),
        stateLabel: 'Balanced',
        health: 10,
        energy: 10,
        calories: 100,
        waterTicks: 1,
        sleepHours: null,
        activityMinutes: null,
      );
      final recent = AvatarDaySnapshot(
        date: AvatarProgressService.dateKey(now),
        stateLabel: 'Active',
        health: 80,
        energy: 90,
        calories: 1900,
        waterTicks: 12,
        sleepHours: 7.5,
        activityMinutes: 30,
      );
      final week = AvatarProgressService.window([old, recent], 7);
      expect(week.length, 1);
      expect(week.single.date, recent.date);
      expect(AvatarProgressService.window([old, recent], 60).length, 2);
    });
  });
}
