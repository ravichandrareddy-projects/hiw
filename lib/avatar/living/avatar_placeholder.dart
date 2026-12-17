// lib/avatar/living/avatar_placeholder.dart
// Animated procedural figure used as (a) the Thermion loading state,
// (b) the graceful fallback when a GLB can't load / device has no Filament
// support, and (c) the live customization preview. It is driven by the
// same AvatarExpression the Thermion viewer maps to GLB morph targets:
// breathing, blinking, idle sway, walking swing and smile/tiredness all
// follow the current lifestyle state. It is a *placeholder*, clearly not
// the final realistic character — the real GLB renders in AvatarViewer.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'avatar_models.dart';

/// Self-animating placeholder with its own ticker. Stops cleanly when
/// [paused] (tab inactive / app backgrounded) to save battery.
class AvatarPlaceholderLive extends StatefulWidget {
  final AvatarCustomization customization;
  final LifestyleState state;
  final bool paused;
  final double yaw; // radians, pseudo-3D turn for the drawn figure
  final double zoom;
  final bool closeUp;

  const AvatarPlaceholderLive({
    super.key,
    required this.customization,
    required this.state,
    this.paused = false,
    this.yaw = 0,
    this.zoom = 1,
    this.closeUp = false,
  });

  @override
  State<AvatarPlaceholderLive> createState() => _AvatarPlaceholderLiveState();
}

class _AvatarPlaceholderLiveState extends State<AvatarPlaceholderLive>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(seconds: 24))
        ..repeat();

  @override
  void initState() {
    super.initState();
    if (widget.paused) _ctrl.stop();
  }

  @override
  void didUpdateWidget(AvatarPlaceholderLive old) {
    super.didUpdateWidget(old);
    if (widget.paused && _ctrl.isAnimating) {
      _ctrl.stop();
    } else if (!widget.paused && !_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) => CustomPaint(
        painter: AvatarPlaceholderPainter(
          t: _ctrl.value * 24.0,
          customization: widget.customization,
          expression: AvatarExpression.of(widget.state),
          state: widget.state,
          yaw: widget.yaw,
          zoom: widget.zoom,
          closeUp: widget.closeUp,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class AvatarPlaceholderPainter extends CustomPainter {
  final double t;
  final AvatarCustomization customization;
  final AvatarExpression expression;
  final LifestyleState state;
  final double yaw;
  final double zoom;
  final bool closeUp;

  AvatarPlaceholderPainter({
    required this.t,
    required this.customization,
    required this.expression,
    required this.state,
    this.yaw = 0,
    this.zoom = 1,
    this.closeUp = false,
  });

  Color _shade(Color c, double f) => Color.fromARGB(
        c.a.toInt(),
        (c.r * 255 * f).clamp(0, 255).round(),
        (c.g * 255 * f).clamp(0, 255).round(),
        (c.b * 255 * f).clamp(0, 255).round(),
      );

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    if (w <= 0 || h <= 0) return;
    final cx = w / 2;
    final groundY = closeUp ? h * 1.04 : h * 0.90;
    final figureH = (closeUp ? h * 1.55 : h * 0.80) *
        zoom *
        customization.heightScale.clamp(0.85, 1.15);
    final headR = figureH * 0.066;
    final legLen = figureH * 0.52;
    final torsoLen = figureH * 0.30;
    final build = customization.buildScale.clamp(0.8, 1.3);

    final breath =
        math.sin(2 * math.pi * expression.breathRate * t);
    final bounce = state == LifestyleState.active
        ? math.sin(2 * math.pi * 1.6 * t).abs() * figureH * 0.02
        : math.sin(2 * math.pi * expression.breathRate * t).abs() *
            figureH *
            expression.bounce;
    final swayX = math.sin(2 * math.pi * expression.breathRate * 0.5 * t) *
        figureH *
        expression.sway;
    final drop = expression.tiredness * figureH * 0.018;

    final hipY = groundY - legLen + bounce * 0.4;
    final shoulderBaseY = hipY - torsoLen - drop;
    final chestLift = breath * figureH * 0.006;
    final shoulderY = shoulderBaseY - chestLift;
    final headCy = shoulderY - headR * 1.55 - drop * 0.6 + bounce * 0.3;
    final headCx = cx + swayX + math.sin(yaw) * headR * 0.35;

    final skin = customization.skinColor;
    final skinLight = _shade(skin, 1.12);
    final skinDark = _shade(skin, 0.82);
    final cloth = customization.clothingColor;
    final clothDark = _shade(cloth, 0.78);
    final pants = _shade(cloth, 0.42);
    final hair = customization.hairColor;

    // ---- ground shadow -----------------------------------------------------
    final shadowScale = (closeUp ? 1.4 : 1.0) * (1 - bounce / figureH);
    final shadowRect = Rect.fromCenter(
      center: Offset(cx, groundY - figureH * 0.004),
      width: figureH * 0.44 * shadowScale,
      height: figureH * 0.07 * shadowScale,
    );
    final shadowPaint = Paint()
      ..shader = RadialGradient(colors: [
        Colors.black.withValues(alpha: 0.30),
        Colors.black.withValues(alpha: 0.0),
      ]).createShader(shadowRect);
    canvas.drawOval(shadowRect, shadowPaint);

    // Pseudo-3D turn: squash horizontally around the figure centre.
    final squash = (math.cos(yaw).abs()).clamp(0.32, 1.0);
    canvas.save();
    canvas.translate(cx, 0);
    canvas.scale(squash, 1);
    canvas.translate(-cx, 0);

    final walkPhase = math.sin(2 * math.pi * 1.6 * t) * expression.locomotion;
    final legSpread = figureH * 0.055 * build;
    final shoulderW = figureH * 0.135 * build * (1 + breath * 0.02);

    // ---- long hair (behind everything) -------------------------------------
    if (customization.hairStyle == 1) {
      final paint = Paint()..color = hair;
      final back = RRect.fromRectAndRadius(
        Rect.fromLTWH(headCx - headR * 1.05, headCy - headR * 0.7,
            headR * 2.1, figureH * 0.22),
        Radius.circular(headR * 0.9),
      );
      canvas.drawRRect(back, paint);
    }

    // ---- legs ---------------------------------------------------------------
    void leg(double side, double swing) {
      final hipX = cx + side * legSpread * 0.7 + swayX * 0.4;
      final footX = cx + side * legSpread + swing * figureH * 0.05;
      final footY = groundY - (swing.abs() * figureH * 0.012);
      final kneeX = (hipX + footX) / 2 + swing * figureH * 0.02;
      final kneeY = (hipY + footY) / 2;
      final legW = figureH * 0.045 * build;
      final path = Path()
        ..moveTo(hipX - legW, hipY)
        ..quadraticBezierTo(kneeX - legW, kneeY, footX - legW * 0.9, footY - figureH * 0.03)
        ..lineTo(footX + legW * 0.9, footY - figureH * 0.03)
        ..quadraticBezierTo(kneeX + legW, kneeY, hipX + legW, hipY)
        ..close();
      final grad = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [pants, _shade(pants, 0.8)],
      ).createShader(Rect.fromLTWH(hipX - legW, hipY, legW * 2, footY - hipY));
      canvas.drawPath(path, Paint()..shader = grad);
      // shoe
      final shoe = RRect.fromRectAndRadius(
        Rect.fromLTWH(footX - legW, footY - figureH * 0.032,
            legW * 2.1, figureH * 0.034),
        Radius.circular(figureH * 0.012),
      );
      canvas.drawRRect(shoe, Paint()..color = const Color(0xFF1C1C1E));
    }

    leg(-1, walkPhase);
    leg(1, -walkPhase);

    // ---- arms (behind torso slightly) --------------------------------------
    void arm(double side, double swing) {
      final shX = cx + side * shoulderW + swayX;
      final shY = shoulderY + figureH * 0.015 + drop * 0.5;
      final out = figureH * (0.045 + expression.tiredness * -0.012);
      final elX = shX + side * out + swing * figureH * 0.03;
      final elY = shY + torsoLen * 0.52;
      final hangIn = side * figureH * 0.01;
      final handX = elX + side * out * 0.5 - hangIn + swing * figureH * 0.045;
      final handY = elY + torsoLen * 0.44;
      final armW = figureH * 0.032 * build;
      // upper arm = sleeve (clothing)
      canvas.drawLine(
        Offset(shX, shY),
        Offset(elX, elY),
        Paint()
          ..color = cloth
          ..strokeWidth = armW * 2.15
          ..strokeCap = StrokeCap.round,
      );
      // forearm = skin
      canvas.drawLine(
        Offset(elX, elY),
        Offset(handX, handY),
        Paint()
          ..color = skin
          ..strokeWidth = armW * 1.7
          ..strokeCap = StrokeCap.round,
      );
      // hand
      canvas.drawCircle(Offset(handX, handY + armW * 0.5), armW * 0.85,
          Paint()..color = skinLight);
      // fitness-band accessory on left wrist
      if (customization.accessory == 3 && side < 0) {
        final p = Offset(
          elX + (handX - elX) * 0.82,
          elY + (handY - elY) * 0.82,
        );
        canvas.drawCircle(p, armW * 0.95, Paint()..color = clothDark);
        canvas.drawCircle(p, armW * 0.42,
            Paint()..color = const Color(0xFF7CFFB2));
      }
    }

    final armSwing = state == LifestyleState.active ? walkPhase : 0.0;
    arm(-1, armSwing);
    arm(1, -armSwing);

    // ---- torso --------------------------------------------------------------
    final torsoTopW = shoulderW * 2 * 0.92;
    final torsoBotW = torsoTopW * (0.78 + (1 - build) * 0.1);
    final torsoPath = Path()
      ..moveTo(cx - torsoTopW / 2 + swayX, shoulderY)
      ..quadraticBezierTo(cx - torsoTopW * 0.52 + swayX, shoulderY + torsoLen * 0.45,
          cx - torsoBotW / 2 + swayX * 0.5, hipY)
      ..lineTo(cx + torsoBotW / 2 + swayX * 0.5, hipY)
      ..quadraticBezierTo(cx + torsoTopW * 0.52 + swayX, shoulderY + torsoLen * 0.45,
          cx + torsoTopW / 2 + swayX, shoulderY)
      ..close();
    final torsoRect = Rect.fromLTWH(
        cx - torsoTopW / 2, shoulderY, torsoTopW, hipY - shoulderY);
    final torsoGrad = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [cloth, clothDark],
    ).createShader(torsoRect);
    canvas.drawPath(torsoPath, Paint()..shader = torsoGrad);
    // soft shoulders cap
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx + swayX, shoulderY + figureH * 0.004),
          width: torsoTopW * 1.02,
          height: figureH * 0.055),
      Paint()..color = cloth.withValues(alpha: 0.85),
    );

    // ---- neck + head ----------------------------------------------------------
    final neckW = headR * 0.62;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(headCx - neckW / 2, headCy + headR * 0.72 - headR * 0.3,
            neckW, headR * 0.85),
        Radius.circular(neckW * 0.4),
      ),
      Paint()..color = skinDark,
    );

    // ears
    for (final s in [-1.0, 1.0]) {
      canvas.drawCircle(
          Offset(headCx + s * headR * 0.94, headCy + headR * 0.08),
          headR * 0.18,
          Paint()..color = skin);
    }

    // head shape
    final headRect = Rect.fromCenter(
      center: Offset(headCx, headCy),
      width: headR * 1.78,
      height: headR * 2.24,
    );
    final headGrad = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [skinLight, skin, skinDark],
      stops: const [0.0, 0.55, 1.0],
    ).createShader(headRect);
    canvas.drawOval(headRect, Paint()..shader = headGrad);

    _drawHair(canvas, headCx, headCy, headR);

    // eyes (blink every ~3.8 s for 130 ms)
    final blinkCycle = t % 3.8;
    final blinking = blinkCycle < 0.13;
    final browTension = switch (customization.face) {
      AvatarFace.auto => expression.tiredness,
      AvatarFace.serious => .60,
      AvatarFace.frustrated => 1.0,
      _ => 0.0,
    };
    final eyeY = headCy - headR * 0.02 + drop * 0.25;
    for (final s in [-1.0, 1.0]) {
      final ex = headCx + s * headR * 0.36;
      if (blinking) {
        canvas.drawLine(
          Offset(ex - headR * 0.11, eyeY),
          Offset(ex + headR * 0.11, eyeY),
          Paint()
            ..color = const Color(0xFF241A12)
            ..strokeWidth = headR * 0.05
            ..strokeCap = StrokeCap.round,
        );
      } else {
        // sclera + iris
        canvas.drawOval(
          Rect.fromCenter(
              center: Offset(ex, eyeY),
              width: headR * 0.26,
              height: headR * 0.3),
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(Offset(ex, eyeY), headR * 0.085,
            Paint()..color = customization.eyeColor);
        canvas.drawCircle(Offset(ex - headR * 0.03, eyeY - headR * 0.035),
            headR * 0.028, Paint()..color = Colors.white);
      }
      // brow: raised when happy, drooped/flat when tired
      final browLift = (1 - browTension) * headR * 0.06 - browTension * headR * 0.05;
      final browTilt = s * browTension * headR * 0.05;
      canvas.drawLine(
        Offset(ex - headR * 0.14, eyeY - headR * 0.30 - browLift + browTilt),
        Offset(ex + headR * 0.14, eyeY - headR * 0.30 - browLift - browTilt),
        Paint()
          ..color = hair
          ..strokeWidth = headR * 0.045
          ..strokeCap = StrokeCap.round,
      );
    }

    // nose (subtle)
    final nose = Path()
      ..moveTo(headCx + headR * 0.02, eyeY + headR * 0.22)
      ..quadraticBezierTo(headCx + headR * 0.09, eyeY + headR * 0.38,
          headCx - headR * 0.02, eyeY + headR * 0.42);
    canvas.drawPath(
      nose,
      Paint()
        ..color = skinDark.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = headR * 0.035
        ..strokeCap = StrokeCap.round,
    );

    // mouth: smile curve driven by expression
    final mouthY = headCy + headR * 0.62;
    final smile = switch (customization.face) {
      AvatarFace.auto => expression.smile,
      AvatarFace.normal => 0.0,
      AvatarFace.smile => .85,
      AvatarFace.serious => -.15,
      AvatarFace.frustrated => -.45,
    };
    final mouthW = headR * (0.34 + smile.abs() * 0.22);
    final mouthCurve = smile * headR * 0.22;
    final mouth = Path()
      ..moveTo(headCx - mouthW, mouthY)
      ..quadraticBezierTo(headCx, mouthY + mouthCurve * 2,
          headCx + mouthW, mouthY - (smile < 0 ? mouthCurve.abs() * 0.4 : 0));
    canvas.drawPath(
      mouth,
      Paint()
        ..color = const Color(0xFF6B3B2A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = headR * 0.045
        ..strokeCap = StrokeCap.round,
    );

    _drawAccessory(canvas, headCx, headCy, headR);

    canvas.restore();

    // soft studio highlight from the left when turned
    final hl = Paint()
      ..shader = RadialGradient(
        center: Alignment(-0.7, -0.5),
        radius: 0.9,
        colors: [
          Colors.white.withValues(alpha: 0.10 + math.sin(yaw).abs() * 0.05),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, hl);
  }

  void _drawHair(Canvas canvas, double cx, double cy, double r) {
    final hair = customization.hairColor;
    final style = customization.hairStyle;
    final paint = Paint()..color = hair;
    if (style == 2) {
      // bun: cap + top knot
      _hairCap(canvas, cx, cy, r, 0.52);
      canvas.drawCircle(Offset(cx - r * 0.08, cy - r * 1.02), r * 0.34, paint);
    } else if (style == 3) {
      _hairCap(canvas, cx, cy, r, 0.30); // crop: higher hairline
    } else if (style == 1) {
      _hairCap(canvas, cx, cy, r, 0.48); // long: cap (back mass drawn earlier)
      for (final s in [-1.0, 1.0]) {
        final side = RRect.fromRectAndRadius(
          Rect.fromLTWH(cx + s * r * 0.72 - r * 0.16, cy - r * 0.55,
              r * 0.34, r * 1.9),
          Radius.circular(r * 0.17),
        );
        canvas.drawRRect(side, paint);
      }
    } else {
      _hairCap(canvas, cx, cy, r, 0.42); // short
    }
  }

  void _hairCap(Canvas canvas, double cx, double cy, double r, double depthFrac) {
    final rect = Rect.fromCenter(
        center: Offset(cx, cy - r * 0.10),
        width: r * 1.86,
        height: r * 2.3);
    final path = Path()..addOval(rect);
    // cut the face opening: only keep the part above the hairline curve
    final hairlineY = cy - r * 0.55 + r * depthFrac;
    final clip = Path()
      ..addRect(Rect.fromLTWH(cx - r * 1.05, cy - r * 1.35, r * 2.1,
          (hairlineY - (cy - r * 1.35)) + r * 0.42));
    canvas.save();
    canvas.clipPath(clip);
    final grad = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [customization.hairColor, _shade(customization.hairColor, 0.7)],
    ).createShader(rect);
    canvas.drawPath(path, Paint()..shader = grad);
    canvas.restore();
  }

  void _drawAccessory(Canvas canvas, double cx, double cy, double r) {
    final acc = customization.accessory;
    if (acc == 1) {
      // cap: dome + brim in clothing-dark
      final capColor = _shade(customization.clothingColor, 0.75);
      final dome = Path()
        ..addArc(
            Rect.fromCenter(
                center: Offset(cx, cy - r * 0.18),
                width: r * 1.95,
                height: r * 1.7),
            math.pi, math.pi);
      canvas.drawPath(dome, Paint()..color = capColor);
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx, cy - r * 0.16),
            width: r * 2.5,
            height: r * 0.34),
        Paint()..color = capColor,
      );
    } else if (acc == 2) {
      // glasses
      final p = Paint()
        ..color = const Color(0xFF22252B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.05;
      for (final s in [-1.0, 1.0]) {
        canvas.drawOval(
          Rect.fromCenter(
              center: Offset(cx + s * r * 0.36, cy - r * 0.02),
              width: r * 0.52,
              height: r * 0.44),
          p,
        );
      }
      canvas.drawLine(Offset(cx - r * 0.10, cy - r * 0.06),
          Offset(cx + r * 0.10, cy - r * 0.06), p);
    } else if (acc == 4) {
      // headphones: band + cups
      final p = Paint()
        ..color = const Color(0xFF22252B)
        ..strokeWidth = r * 0.13
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final band = Path()
        ..addArc(
            Rect.fromCenter(
                center: Offset(cx, cy - r * 0.05),
                width: r * 2.05,
                height: r * 2.0),
            math.pi * 1.08, math.pi * 0.84);
      canvas.drawPath(band, p);
      for (final s in [-1.0, 1.0]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(cx + s * r * 0.98, cy + r * 0.10),
                width: r * 0.34,
                height: r * 0.62),
            Radius.circular(r * 0.14),
          ),
          Paint()..color = const Color(0xFF22252B),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant AvatarPlaceholderPainter old) =>
      old.t != t ||
      old.customization != customization ||
      old.expression != expression ||
      old.yaw != yaw ||
      old.zoom != zoom ||
      old.closeUp != closeUp;
}
