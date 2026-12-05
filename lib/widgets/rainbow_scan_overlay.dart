// lib/widgets/rainbow_scan_overlay.dart
// DayTrace-inspired fluid rainbow aurora foggy animation overlay for food scanning analysis.
// Renders ethereal organic waves and luminous rainbow mist moving across the entire screen,
// with a floating glassmorphic photo card and scanning laser beam.

import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../services/aurora_shader_service.dart';

/// Luminous spectral colors matching DayTrace Aurora flow
const List<Color> _kAuroraColors = [
  Color(0xFF00F5A6), // Vibrant Polar Emerald
  Color(0xFF0DD1E0), // Glacial Aqua Teal
  Color(0xFF6161F5), // Royal Polar Indigo
  Color(0xFFC738D6), // Ethereal Nocturnal Magenta
  Color(0xFFFFA626), // Radiant Amber
  Color(0xFF00F5A6), // Wrap-around for seamless cycle
];

class RainbowScanOverlay extends StatefulWidget {
  final String statusText;
  final ImageProvider? image;
  final String? title;
  final String? categoryLabel;
  final Widget? customContent;

  const RainbowScanOverlay({
    super.key,
    required this.statusText,
    this.image,
    this.title,
    this.categoryLabel,
    this.customContent,
  });

  @override
  State<RainbowScanOverlay> createState() => _RainbowScanOverlayState();
}

class _RainbowScanOverlayState extends State<RainbowScanOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _auroraController;
  late final AnimationController _scanLaserController;
  late final AnimationController _pulseController;

  ui.FragmentProgram? _program = AuroraShaderService.program;
  bool _shaderFailed = false;

  @override
  void initState() {
    super.initState();
    // 1. Continuous infinite elapsed time controller (matching DayTrace)
    _auroraController = AnimationController(
      vsync: this,
      duration: const Duration(days: 9999),
    )..forward();

    // 2. Smooth vertical laser scan beam
    _scanLaserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    // 3. Gentle breathing pulse for status badge & card glow
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    if (_program == null) {
      _loadShader();
    }
  }

  Future<void> _loadShader() async {
    await AuroraShaderService.preload();
    if (mounted) {
      setState(() {
        _program = AuroraShaderService.program;
        if (_program == null) _shaderFailed = true;
      });
    }
  }

  @override
  void dispose() {
    _auroraController.dispose();
    _scanLaserController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── LAYER 1: DAYTRACE RAINBOW AURORA FOG (CONTINUOUS ORGANIC FLOW) ──
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _auroraController,
              builder: (ctx, _) {
                final elapsedUs = _auroraController.lastElapsedDuration?.inMicroseconds.toDouble() ?? 0.0;
                final timeSec = elapsedUs / 1000000.0;
                if (_program != null && !_shaderFailed) {
                  return CustomPaint(
                    painter: _ShaderAuroraPainter(
                      program: _program!,
                      time: timeSec,
                    ),
                  );
                }
                // High-performance canvas fog fallback (continuous flowing atmospheric ribbons)
                return CustomPaint(
                  painter: _DayTraceAuroraFogPainter(
                    timeSeconds: timeSec,
                  ),
                );
              },
            ),
          ),

          // ── LAYER 2: FLOATING GLASS CARD & CENTRAL SCANNING ──
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24.w),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Top Scanning Brand Pill
                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (ctx, child) {
                          final pulse = _pulseController.value;
                          return Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 16.w, vertical: 7.h),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.10 + pulse * 0.05),
                              borderRadius: BorderRadius.circular(20.r),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.25 + pulse * 0.15),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF00F5A6).withValues(alpha: 0.20 + pulse * 0.15),
                                  blurRadius: 16.r,
                                  spreadRadius: 1.r,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8.w,
                                  height: 8.w,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xFF00F5A6),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF00F5A6).withValues(alpha: 0.8),
                                        blurRadius: 8.r,
                                        spreadRadius: 2.r,
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Text(
                                  'AI NUTRITION SCANNER',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5.sp,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      SizedBox(height: 24.h),

                      // ── MAIN FLOATING PHOTO CARD WITH AMBIENT RAINBOW BORDER ──
                      AnimatedBuilder(
                        animation: _auroraController,
                        builder: (ctx, _) {
                          final rot = _auroraController.value * 2 * math.pi;
                          return Container(
                            width: 290.w,
                            height: 290.w,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(30.r),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.45),
                                  blurRadius: 36.r,
                                  spreadRadius: 4.r,
                                  offset: Offset(0, 14.h),
                                ),
                                BoxShadow(
                                  color: _kAuroraColors[((_auroraController.value * (_kAuroraColors.length - 1)).floor()) % _kAuroraColors.length]
                                      .withValues(alpha: 0.35),
                                  blurRadius: 30.r,
                                  spreadRadius: 2.r,
                                ),
                              ],
                            ),
                            child: Stack(
                              clipBehavior: Clip.antiAlias,
                              children: [
                                // Luminous flowing rainbow border stroke
                                Positioned.fill(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(30.r),
                                      gradient: SweepGradient(
                                        colors: _kAuroraColors,
                                        transform: GradientRotation(rot),
                                      ),
                                    ),
                                  ),
                                ),

                                // Inner Photo Mask
                                Positioned.fill(
                                  top: 2.5,
                                  left: 2.5,
                                  right: 2.5,
                                  bottom: 2.5,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(27.5.r),
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        // Captured Image / Content
                                        if (widget.image != null)
                                          Image(
                                            image: widget.image!,
                                            fit: BoxFit.cover,
                                          )
                                        else if (widget.customContent != null)
                                          widget.customContent!
                                        else
                                          Container(
                                            decoration: const BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                                colors: [
                                                  Color(0xFF161C28),
                                                  Color(0xFF0F121B),
                                                ],
                                              ),
                                            ),
                                            child: Center(
                                              child: Icon(
                                                Icons.restaurant_rounded,
                                                size: 52.sp,
                                                color: Colors.white.withValues(alpha: 0.8),
                                              ),
                                            ),
                                          ),

                                        // Soft Glass Frost Overlay
                                        Container(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Colors.transparent,
                                                Colors.black.withValues(alpha: 0.35),
                                              ],
                                            ),
                                          ),
                                        ),

                                        // Scanning Laser Beam Gliding Vertically
                                        AnimatedBuilder(
                                          animation: _scanLaserController,
                                          builder: (ctx, child) {
                                            final topOffset =
                                                _scanLaserController.value *
                                                    (285.w - 30.h);
                                            return Positioned(
                                              top: topOffset,
                                              left: 0,
                                              right: 0,
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  // Laser line
                                                  Container(
                                                    height: 2.2,
                                                    decoration: BoxDecoration(
                                                      gradient: const LinearGradient(
                                                        colors: [
                                                          Colors.transparent,
                                                          Color(0xFF00F5A6),
                                                          Color(0xFF0DD1E0),
                                                          Colors.white,
                                                          Color(0xFF0DD1E0),
                                                          Color(0xFF00F5A6),
                                                          Colors.transparent,
                                                        ],
                                                        stops: [
                                                          0.0, 0.15, 0.35, 0.5, 0.65, 0.85, 1.0
                                                        ],
                                                      ),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: const Color(0xFF00F5A6)
                                                              .withValues(alpha: 0.9),
                                                          blurRadius: 10.r,
                                                          spreadRadius: 2.r,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  // Laser light curtain
                                                  Container(
                                                    height: 24.h,
                                                    decoration: BoxDecoration(
                                                      gradient: LinearGradient(
                                                        begin: Alignment.topCenter,
                                                        end: Alignment.bottomCenter,
                                                        colors: [
                                                          const Color(0xFF00F5A6)
                                                              .withValues(alpha: 0.28),
                                                          Colors.transparent,
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      SizedBox(height: 32.h),

                      // ── ANIMATED STATUS PILL & DESCRIPTION ──
                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (ctx, _) {
                          return Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 20.w, vertical: 12.h),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10141E)
                                  .withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(18.r),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.16),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.4),
                                  blurRadius: 20.r,
                                  offset: Offset(0, 6.h),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Pulsing glowing dot
                                Container(
                                  width: 10.w,
                                  height: 10.w,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xFF00F5A6),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF00F5A6)
                                            .withValues(alpha: 0.6 + _pulseController.value * 0.4),
                                        blurRadius: 12.r,
                                        spreadRadius: 2.r,
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: 12.w),
                                Flexible(
                                  child: Text(
                                    widget.statusText.isNotEmpty
                                        ? widget.statusText
                                        : 'Analyzing nutritional composition...',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14.5.sp,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.3,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      SizedBox(height: 12.h),

                      // Subtitle hint
                      Text(
                        'Mapping calories, macros & smart add-ons...',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Native GLSL Fragment Shader painter for Impeller/Skia
class _ShaderAuroraPainter extends CustomPainter {
  final ui.FragmentProgram program;
  final double time;

  _ShaderAuroraPainter({required this.program, required this.time});

  @override
  void paint(Canvas canvas, Size size) {
    final shader = program.fragmentShader();
    shader.setFloat(0, time);
    shader.setFloat(1, size.width);
    shader.setFloat(2, size.height);
    shader.setFloat(3, size.width / 2);
    shader.setFloat(4, size.height / 2);

    final paint = Paint()
      ..shader = shader
      ..blendMode = BlendMode.srcOver;

    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(_ShaderAuroraPainter old) => old.time != time;
}

/// Smooth 60fps Canvas Aurora Fog Painter replicating DayTrace's organic rainbow ribbons
class _DayTraceAuroraFogPainter extends CustomPainter {
  final double timeSeconds;

  _DayTraceAuroraFogPainter({required this.timeSeconds});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // AMOLED pitch nocturnal dark sky base (#0B0E14)
    final bgPaint = Paint()..color = const Color(0xFF0B0E14);
    canvas.drawRect(rect, bgPaint);

    final t = timeSeconds * 0.18;

    // 1. Full-screen diagonal flowing rainbow aurora ribbon
    final rot1 = (t * 0.4) % (2 * math.pi);
    final p1 = Paint()
      ..shader = LinearGradient(
        begin: Alignment(-1.0 + math.sin(t * 0.5) * 0.4, -1.0),
        end: Alignment(1.0 - math.cos(t * 0.4) * 0.4, 1.0),
        colors: [
          const Color(0xFF00F5A6).withValues(alpha: 0.35), // Polar Emerald
          const Color(0xFF0DD1E0).withValues(alpha: 0.28), // Glacial Cyan
          const Color(0xFF6161F5).withValues(alpha: 0.38), // Royal Indigo
          const Color(0xFFC738D9).withValues(alpha: 0.35), // Nocturnal Magenta
          const Color(0xFFFFA82E).withValues(alpha: 0.25), // Radiant Amber
          const Color(0xFF00F5A6).withValues(alpha: 0.35),
        ],
        stops: const [0.0, 0.22, 0.45, 0.70, 0.88, 1.0],
        transform: GradientRotation(rot1),
      ).createShader(rect);
    canvas.drawRect(rect, p1);

    // 2. Cross-flowing secondary atmospheric veil (counter-flow)
    final rot2 = (-t * 0.3 + 1.2) % (2 * math.pi);
    final p2 = Paint()
      ..shader = LinearGradient(
        begin: Alignment(1.0, -0.8 + math.cos(t * 0.6) * 0.3),
        end: Alignment(-1.0, 0.8 - math.sin(t * 0.6) * 0.3),
        colors: [
          const Color(0xFF0DD1E0).withValues(alpha: 0.22),
          const Color(0xFF6161F5).withValues(alpha: 0.26),
          const Color(0xFFC738D9).withValues(alpha: 0.22),
          Colors.transparent,
        ],
        stops: const [0.0, 0.38, 0.75, 1.0],
        transform: GradientRotation(rot2),
      ).createShader(rect)
      ..blendMode = BlendMode.screen;
    canvas.drawRect(rect, p2);

    // 3. Perimeter & bottom aurora concentration glow (DayTrace edge glow)
    final sweep = Paint()
      ..shader = SweepGradient(
        colors: [
          const Color(0xFF00F5A6).withValues(alpha: 0.30),
          const Color(0xFF0DD1E0).withValues(alpha: 0.28),
          const Color(0xFF6161F5).withValues(alpha: 0.32),
          const Color(0xFFC738D9).withValues(alpha: 0.35),
          const Color(0xFFFFA82E).withValues(alpha: 0.25),
          const Color(0xFF00F5A6).withValues(alpha: 0.30),
        ],
        transform: GradientRotation(t * 0.25),
      ).createShader(rect)
      ..blendMode = BlendMode.screen;

    canvas.saveLayer(rect, Paint());
    canvas.drawRect(rect, sweep);
    // Soft center mask so glow emphasizes edges and corners
    final maskPaint = Paint()
      ..shader = RadialGradient(
        radius: 0.90,
        colors: [
          Colors.black.withValues(alpha: 0.75),
          Colors.transparent,
        ],
        stops: const [0.35, 1.0],
      ).createShader(rect)
      ..blendMode = BlendMode.dstOut;
    canvas.drawRect(rect, maskPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DayTraceAuroraFogPainter old) =>
      old.timeSeconds != timeSeconds;
}
