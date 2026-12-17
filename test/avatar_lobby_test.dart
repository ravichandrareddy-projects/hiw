import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:hiw/avatar/avatar_store.dart';
import 'package:hiw/avatar/living/avatar_stage.dart';
import 'package:hiw/hive/avatar_hive_model.dart';
import 'package:hiw/hive/food_hive_model.dart';
import 'package:hiw/screens/avatar_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('directional hair response decays to rest after a fast turn', () {
    for (final direction in [-1, 1]) {
      final camera = AvatarOrbit()..yaw = .7 * direction;
      camera.advance(1 / 60, false);
      expect(camera.sway * direction, lessThan(0));
      for (var i = 0; i < 180; i++) {
        camera.advance(1 / 60, false);
        expect(camera.sway.abs(), lessThanOrEqualTo(1));
      }
      expect(camera.sway.abs(), lessThan(.001));
    }
  });

  setUpAll(() async {
    Hive.registerAdapter(AvatarHiveAdapter());
    Hive.registerAdapter(FoodHiveAdapter());
    await Hive.openBox<AvatarHive>('avatarBox', bytes: Uint8List(0));
    await Hive.openBox<FoodHive>('foodBox', bytes: Uint8List(0));
    for (final name in ['metaBox', 'avatarMetaBox', 'waterBox']) {
      await Hive.openBox(name, bytes: Uint8List(0));
    }
    AvatarStore();
  });
  tearDownAll(Hive.close);
  testWidgets(
      'the fifth tab shows three live scores and consumes each reward once',
      (tester) async {
    SharedPreferences.setMockInitialValues(
        {'livingAvatarCustomizationV1': '{}'});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // An inactive MainShell tab uses the same HUD with the native surface suspended.
    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, child) => const MaterialApp(
          home: Scaffold(
              body: AvatarScreen(
        healthPercent: 0,
        energyPercent: 0,
        staminaPercent: 0,
        isActive: false,
      ))),
    ));
    await tester.pump();
    for (final title in ['Health', 'Energy', 'Stamina']) {
      expect(find.text(title), findsOneWidget);
    }
    expect(find.byType(LinearProgressIndicator), findsNWidgets(3));
    expect(find.byType(GridView), findsNothing);
    await tester.runAsync(() async {
      final store = AvatarStore();
      store.applyHealthEnergy(
          healthDelta: 3.2,
          energyBase: 3.85,
          energyBonus: 10,
          isBonusEligible: true,
          junkConsumed: false);
      expect(store.takeReaction(), 'Reaction_Food');
      expect(store.takeReaction(), isNull);
      store.addStaminaFromWater();
      expect(store.takeReaction(), 'Reaction_Water');
      expect(store.takeReaction(), isNull);
      expect(store.avatar.energy, closeTo(13.85, .0001));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('3.2 / 100'), findsOneWidget);
    expect(find.text('1.0 / 100'), findsOneWidget);
    await tester.tap(find.text('Customize avatar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Sportswear'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
