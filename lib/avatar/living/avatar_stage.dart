import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:thermion_flutter/thermion_flutter.dart';
import 'avatar_models.dart';

/// A camera orbit and a damped hair response share one display clock. Angles are
/// unwrapped, so crossing the back of the character never reverses the spring.
class AvatarOrbit {
  double yaw = 0, pitch = 0, zoom = 1, focus = 0;
  double _angle = 0, _elevation = 0, _magnification = 1, _focus = 0;
  double _spring = 0, _velocity = 0, _startZoom = 1;
  double? _projectedAspect;
  double get sway => _spring.clamp(-1.0, 1.0);

  void reset(bool close) {
    yaw = _angle - math.atan2(math.sin(_angle), math.cos(_angle));
    pitch = 0;
    zoom = 1;
    focus = close ? 1 : 0;
  }

  void begin() => _startZoom = zoom;

  void drag(ScaleUpdateDetails details) {
    if (details.pointerCount == 1) {
      yaw -= details.focalPointDelta.dx * .012;
      pitch = (pitch + details.focalPointDelta.dy * .005).clamp(-.36, .32);
    } else {
      zoom = (_startZoom * details.scale).clamp(.72, focus == 1 ? 1.42 : 2.2);
    }
  }

  bool advance(double dt, bool spin) {
    if (spin) yaw += dt * .45;
    final blend = 1 - math.exp(-15 * dt);
    final turn = (yaw - _angle) * blend;
    _angle += turn;
    _elevation += (pitch - _elevation) * blend;
    _magnification += (zoom - _magnification) * blend;
    _focus += (focus - _focus) * blend;
    _velocity += (-125 * _spring - 14 * _velocity) * dt - 22 * turn;
    _velocity = _velocity.clamp(-12.0, 12.0);
    _spring = (_spring + _velocity * dt).clamp(-1.0, 1.0);
    return spin || (yaw - _angle).abs() + (pitch - _elevation).abs() +
        (zoom - _magnification).abs() + (focus - _focus).abs() +
        _spring.abs() + _velocity.abs() > .0005;
  }

  Future<void> position(ThermionViewer viewer, double aspect, double height) async {
    final camera = await viewer.getActiveCamera();
    if (_projectedAspect != aspect) {
      await camera.setProjectionFromVerticalFieldOfView(40, .03, 50, aspect);
      _projectedAspect = aspect;
    }
    // GLBs are centered in a two-unit cube. Frame by the limiting dimension.
    final target = Vector3(0, (.83 * _focus) * height, .08 * _focus);
    final halfHeight = 1.17 * (1 - _focus) + .235 * _focus;
    final halfWidth = .44 * (1 - _focus) + .17 * _focus;
    final radius = math.max(halfHeight, halfWidth / aspect) /
        (math.tan(math.pi / 9) * _magnification);
    final horizontal = radius * math.cos(_elevation);
    await camera.lookAt(target + Vector3(horizontal * math.sin(_angle),
        radius * math.sin(_elevation), horizontal * math.cos(_angle)), focus: target);
  }
}

/// Bind once per GLB. Morph targets on the hair and kit are independent of
/// facial glTF channels, so a blink never resets a wardrobe or drag adjustment.
class AvatarAppearance {
  final ThermionAsset asset;
  final List<MorphTargetSet> hair = [];
  final List<MorphTargetSet> clothing = [];
  final Map<String, MaterialInstance> _materials = {};
  late final Matrix4 _original;
  AvatarAppearance(this.asset);

  Future<void> bind(List<MorphTargetSet> sets) async {
    _original = await asset.getLocalTransform();
    for (final set in sets) {
      final names = set.targets.map((t) => t.name);
      if (names.contains('Sway_Left')) hair.add(set);
      if (names.contains('Relaxed_Fit')) clothing.add(set);
    }
    final entities = await asset.getChildEntities();
    final names = await asset.getChildEntityNames();
    final materials = await asset.getMaterialInstancesAsMap();
    for (var i = 0; i < entities.length; i++) {
      final name = names[i];
      final list = materials[entities[i]];
      if (name == null || list == null || list.isEmpty) continue;
      _materials[name.replaceFirst(RegExp(r'^(Adam|Eve) '), '')] = list.first;
    }
  }

  Future<void> respond(double amount) async {
    for (final set in hair) {
      if (asset.isDestroyed) return;
      await set.setWeights({'Sway_Left': math.max(0.0, amount),
        'Sway_Right': math.max(0.0, -amount)});
    }
  }

  Future<void> apply(AvatarCustomization c) async {
    final fit = c.outfit == 1 ? 1.0 : c.outfit == 2 ? .55 : 0.0;
    for (final set in clothing) {
      if (asset.isDestroyed) return;
      await set.setWeight('Relaxed_Fit', fit);
    }
    for (final set in hair) {
      if (asset.isDestroyed) return;
      await set.setWeight('Hair_Style', c.hairStyle == 0 ? 0 : 1);
    }
    Future<void> tint(String part, double r, double g, double b) async {
      if (asset.isDestroyed) return;
      await _materials[part]?.setParameterFloat4('baseColorFactor', r, g, b, 1);
    }
    final skin = c.skinColor;
    final base = AvatarCustomization.skinTones[3];
    await tint('Body', math.pow(skin.r / base.r, 1.6).toDouble(),
        math.pow(skin.g / base.g, 1.5).toDouble(), math.pow(skin.b / base.b, 1.4).toDouble());
    final pigment = c.hairColor;
    for (final part in ['Hair', 'Hair cards']) {
      await tint(part, pigment.r * 6, pigment.g * 6, pigment.b * 6);
    }
    final eye = c.eyeColor;
    await tint('Eyes', .81 + eye.r, .86 + eye.g, .88 + eye.b);
    final top = c.clothingColor;
    await tint('Training Tee', .53 + top.r * 2.8, .30 + top.g * 1.14, .34 + top.b * 1.45);
    await tint('Joggers', c.outfit == 2 ? 2.2 : 1, c.outfit == 2 ? 2.6 : 1, c.outfit == 2 ? 3.2 : 1);
    final shoe = c.lightShoes ? 1.0 : .22;
    await tint('Trainers', shoe, shoe, shoe);
    if (!asset.isDestroyed) {
      final scale = Matrix4.diagonal3Values(c.buildScale, c.heightScale, c.buildScale);
      await asset.setTransform(scale * _original);
    }
  }
}
