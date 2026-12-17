import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiw/avatar/living/avatar_models.dart';
import 'package:hiw/avatar/living/avatar_stage.dart';
import 'package:thermion_dart/thermion_dart.dart';
import 'package:thermion_dart/src/filament/src/implementation/ffi_filament_app.dart';

void main() {
  test('Filament evaluates V2 body motion while a facial clip is playing', () async {
    await FFIFilamentApp.create(config: FFIFilamentConfig(backend: Backend.NOOP));
    final app = FilamentApp.instance!;
    try {
      for (final gender in AvatarGender.values) {
        final asset = await app.loadGltfFromBuffer(await File(gender.bundledAsset).readAsBytes());
        try {
          final clips = await asset.getGltfAnimationNames();
          expect(clips, containsAll(['Idle_Look_Around','Idle_Double_Blink','Reaction_Food',
            'Reaction_Water','Reaction_Celebration']));
          await asset.transformToUnitCube();
          final appearance = AvatarAppearance(asset);
          await appearance.bind(await asset.getMorphTargetSets());
          expect(appearance.hair, hasLength(2));
          expect(appearance.clothing, hasLength(2));
          await appearance.apply(AvatarCustomization(gender: gender, hairStyle: 1, outfit: 1));
          await appearance.respond(.75);
          await appearance.respond(-.35);
          await appearance.respond(0);
          final bones = await asset.getBones();
          final names = await asset.getBoneNames();
          final head = bones[names.indexOf('head')];
          final targets = (await asset.getMorphTargetSets())
              .expand((set) => set.targets).map((target) => target.name).toSet();
          expect(targets, containsAll(['Eyes_Closed', 'Look_Left', 'Look_Right', 'Smile']));
          var tick = 1000000000;
          final clock = Stopwatch()..start();
          for (final idle in ['Idle_Look_Around', 'Idle_Breathing', 'Idle_Hand_Adjustment']) {
            await asset.playGltfAnimation(clips.indexOf(idle), loop: true);
            for (final preset in AvatarFace.values) {
              final face = clips.indexOf(preset.v2Clip(LifestyleState.balanced));
              expect(face, greaterThanOrEqualTo(0));
              await asset.playGltfAnimation(face, loop: true, replaceActive: false);
              await app.animationManager.update(tick);
              final first = List<double>.of((await asset.getLocalTransform(entity: head)).storage);
              tick += 3700000000;
              await app.animationManager.update(tick++);
              final next = (await asset.getLocalTransform(entity: head)).storage;
              expect([for (int i=0; i<16; i++) (first[i]-next[i]).abs()].reduce((a,b)=>a>b?a:b), greaterThan(.00001));
              await asset.stopGltfAnimation(face);
            }
          }
          clock.stop();
          print('${gender.name} 30 headless animation updates and transform checks in ${clock.elapsedMilliseconds} ms');
        } finally {
          await app.destroyAsset(asset);
        }
      }
    } finally {
      await app.destroy();
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
