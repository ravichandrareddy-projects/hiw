import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../themes/hiw_theme.dart';

/// Instant-start HIW Intro built around the new DNA · Fitness · Leaf emblem:
/// - 0.00s (Frame 1): Starts animating immediately (no static boot freeze!) while
///                    Hive, 1M DB, shaders, and notifications init concurrently.
/// - 0.00s – 0.65s:   Bold full-scale emblem blooms (116 → 142) with curved cyan-to-lime
///                    DNA energy arc & ambient glow sweeping in right away.
/// - 0.45s – 1.05s:   Emblem glides smoothly upward (`easeInOutCubic`), revealing `H I W`.
/// - 0.90s – 2.25s:   `HEALTH IS` + tumbler swiftly cycles WEALTH → WISDOM → WELLNESS → WIN 🏆.
/// - 2.30s – 2.60s:   Silky crossfade exit into the app (tap anywhere to enter immediately).
class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;

  const SplashScreen({super.key, required this.onDone});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _master;
  late final AnimationController _ambient;
  late final AnimationController _wordController;

  static const List<String> _wWords = ['Wealth', 'Wisdom', 'Wellness', 'WIN'];
  int _wordIndex = 0;
  Timer? _wordCycleTimer;
  Timer? _wordStartTimer;
  Timer? _totalTimer;
  bool _done = false;

  @override
  void initState() {
    super.initState();

    // Snappy 2.6-second total intro — motion starts on Frame 1
    _master = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..forward();

    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _wordController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );

    // Rapid tumbler starts at 0.95s so WIN 🏆 locks cleanly at ~1.75s
    _wordStartTimer = Timer(const Duration(milliseconds: 950), () {
      if (mounted && !_done) _cycleNextWord();
    });

    _totalTimer = Timer(const Duration(milliseconds: 2600), _finish);
  }

  void _cycleNextWord() {
    if (!mounted || _done) return;
    if (_wordIndex < _wWords.length - 1) {
      _wordController.forward(from: 0.0).then((_) {
        _wordCycleTimer = Timer(const Duration(milliseconds: 80), () {
          if (!mounted || _done) return;
          setState(() => _wordIndex++);
          _cycleNextWord();
        });
      });
    } else {
      _wordController.forward(from: 0.0);
    }
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _totalTimer?.cancel();
    _wordStartTimer?.cancel();
    _wordCycleTimer?.cancel();
    _master.dispose();
    _ambient.dispose();
    _wordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = HiwTheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;

    const cyanColor = Color(0xFF00C9E8);
    const limeColor = Color(0xFF43D918);
    final hColor = isDark ? const Color(0xFF39F264) : const Color(0xFF0E9F4D);
    final iColor = isDark ? const Color(0xFF1AE6FF) : const Color(0xFF009EC2);
    final wColor = isDark ? const Color(0xFFFFA726) : const Color(0xFFE86A1D);
    final winGold = isDark ? const Color(0xFFFFD700) : const Color(0xFFD49B00);
    final mutedColor = t.mutedColor;

    // Zero static hold — motion begins at 0.00!
    final bloomAnim = CurvedAnimation(
      parent: _master,
      curve: const Interval(0.00, 0.25, curve: Curves.easeOutCubic),
    );
    final energySweepAnim = CurvedAnimation(
      parent: _master,
      curve: const Interval(0.00, 0.42, curve: Curves.easeInOutCubic),
    );
    final logoMoveAnim = CurvedAnimation(
      parent: _master,
      curve: const Interval(0.16, 0.42, curve: Curves.easeInOutCubic),
    );
    final lettersFadeAnim = CurvedAnimation(
      parent: _master,
      curve: const Interval(0.24, 0.40, curve: Curves.easeIn),
    );
    final lettersMoveAnim = CurvedAnimation(
      parent: _master,
      curve: const Interval(0.24, 0.42, curve: Curves.easeOutCubic),
    );
    final subAnim = CurvedAnimation(
      parent: _master,
      curve: const Interval(0.32, 0.46, curve: Curves.easeOut),
    );
    final winGlowAnim = CurvedAnimation(
      parent: _master,
      curve: const Interval(0.68, 0.86, curve: Curves.easeOut),
    );
    final exitFade = CurvedAnimation(
      parent: _master,
      curve: const Interval(0.88, 1.00, curve: Curves.easeIn),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _finish,
      child: Scaffold(
        backgroundColor: bgColor,
        body: AnimatedBuilder(
          animation: Listenable.merge([_master, _ambient]),
          builder: (context, child) {
            final fadeOut = (1.0 - exitFade.value).clamp(0.0, 1.0);
            final exitScale = 1.0 + exitFade.value * 0.03;

            return Opacity(
              opacity: fadeOut,
              child: Transform.scale(
                scale: exitScale,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _AmbientBioPainter(
                          ambientT: _ambient.value,
                          bloom: (0.25 + 0.75 * bloomAnim.value).clamp(0.0, 1.0),
                          liftT: logoMoveAnim.value,
                          isDark: isDark,
                        ),
                      ),
                    ),
                    Center(
                      child: Transform.translate(
                        offset: Offset(0, (1.0 - logoMoveAnim.value) * 66.h),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // ── 1. Bold Full-Scale Emblem + DNA Aura ──
                            SizedBox(
                              width: 185.w,
                              height: 185.w,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Positioned.fill(
                                    child: CustomPaint(
                                      painter: _LogoAuraPainter(
                                        sweepT: energySweepAnim.value,
                                        ambientT: _ambient.value,
                                        winPulse: winGlowAnim.value,
                                        isDark: isDark,
                                      ),
                                    ),
                                  ),
                                  Transform.scale(
                                    scale: 1.0 + bloomAnim.value * 0.22,
                                    child: SizedBox(
                                      width: 116.w,
                                      height: 116.w,
                                      child: _SheenLogo(
                                        sheenProgress: energySweepAnim.value,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            SizedBox(height: 12.h),

                            // ── 2. Crisp Brand Letters: H · I · W ──
                            Opacity(
                              opacity: lettersFadeAnim.value.clamp(0.0, 1.0),
                              child: Transform.translate(
                                offset: Offset(
                                    0, (1.0 - lettersMoveAnim.value) * 18.h),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    _buildCleanLetter('H', hColor),
                                    SizedBox(width: 6.w),
                                    _buildCleanLetter('I', iColor),
                                    SizedBox(width: 6.w),
                                    _buildCleanLetter('W', wColor),
                                  ],
                                ),
                              ),
                            ),

                            SizedBox(height: 16.h),

                            // ── 3. Tagline Row: HEALTH IS [TUMBLER] ──
                            Opacity(
                              opacity: subAnim.value.clamp(0.0, 1.0),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    'HEALTH',
                                    style: TextStyle(
                                      fontSize: 15.sp,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 2.5.w,
                                      color: cyanColor,
                                    ),
                                  ),
                                  SizedBox(width: 7.w),
                                  Text(
                                    'IS',
                                    style: TextStyle(
                                      fontSize: 15.sp,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 2.5.w,
                                      color: limeColor,
                                    ),
                                  ),
                                  SizedBox(width: 8.w),
                                  _buildWordPill(
                                    isDark: isDark,
                                    winGold: winGold,
                                    wColor: wColor,
                                  ),
                                ],
                              ),
                            ),

                            SizedBox(height: 30.h),

                            // ── 4. Subtle tap prompt ──
                            Opacity(
                              opacity: CurvedAnimation(
                                parent: _master,
                                curve: const Interval(0.42, 0.62,
                                    curve: Curves.easeIn),
                              ).value,
                              child: Text(
                                'tap to enter',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 1.5.w,
                                  color: mutedColor.withValues(alpha: 0.55),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildWordPill({
    required bool isDark,
    required Color winGold,
    required Color wColor,
  }) {
    final isFinal = _wordIndex == _wWords.length - 1;
    return Container(
      height: 34.h,
      constraints: BoxConstraints(minWidth: 112.w),
      padding: EdgeInsets.symmetric(horizontal: 12.w),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(17.r),
        border: Border.all(
          color: isFinal
              ? winGold.withValues(alpha: 0.78)
              : wColor.withValues(alpha: 0.30),
          width: 1.4,
        ),
        boxShadow: isFinal
            ? [
                BoxShadow(
                  color: winGold.withValues(alpha: 0.28),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _wordController,
          builder: (context, _) {
            final currentWord = _wWords[_wordIndex];
            double translateY = 0.0;
            double opacity = 1.0;

            if (isFinal) {
              final val = Curves.easeOutCubic.transform(_wordController.value);
              translateY = (1.0 - val) * 12.h;
              opacity = _wordController.value.clamp(0.0, 1.0);
            } else {
              final v = _wordController.value;
              if (v < 0.5) {
                final p = v / 0.5;
                translateY = (1.0 - Curves.easeOutCubic.transform(p)) * 18.h;
                opacity = p;
              } else {
                final p = (v - 0.5) / 0.5;
                translateY = -Curves.easeInCubic.transform(p) * 18.h;
                opacity = 1.0 - p;
              }
            }

            return Transform.translate(
              offset: Offset(0, translateY),
              child: Opacity(
                opacity: opacity.clamp(0.0, 1.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      currentWord.toUpperCase(),
                      style: TextStyle(
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.8.w,
                        color: isFinal ? winGold : wColor,
                      ),
                    ),
                    if (isFinal) ...[
                      SizedBox(width: 4.w),
                      Text('🏆', style: TextStyle(fontSize: 13.sp)),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCleanLetter(String letter, Color color) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      child: Text(
        letter,
        style: TextStyle(
          fontSize: 64.sp,
          fontWeight: FontWeight.w900,
          color: color,
          letterSpacing: 2.w,
          shadows: [
            Shadow(
              color: color.withValues(alpha: 0.25),
              blurRadius: 18,
              offset: const Offset(0, 4),
            ),
          ],
        ),
      ),
    );
  }
}

/// Applies a soft diagonal metallic highlight sheen over the transparent logo.
class _SheenLogo extends StatelessWidget {
  final double sheenProgress;
  const _SheenLogo({required this.sheenProgress});

  @override
  Widget build(BuildContext context) {
    final logo = Image.asset(
      'assets/logo.png',
      fit: BoxFit.contain,
    );
    if (sheenProgress <= 0.02 || sheenProgress >= 0.98) {
      return logo;
    }
    final slide = -1.2 + sheenProgress * 2.4;
    return Stack(
      alignment: Alignment.center,
      children: [
        logo,
        Positioned.fill(
          child: ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              return LinearGradient(
                begin: Alignment(slide - 0.35, -1.0),
                end: Alignment(slide + 0.35, 1.0),
                colors: [
                  Colors.white.withValues(alpha: 0.0),
                  Colors.white.withValues(alpha: 0.38),
                  Colors.white.withValues(alpha: 0.0),
                ],
                stops: const [0.0, 0.5, 1.0],
              ).createShader(bounds);
            },
            child: logo,
          ),
        ),
      ],
    );
  }
}

/// Soft ambient cyan + emerald glow and gentle bio-particles behind the intro stage.
class _AmbientBioPainter extends CustomPainter {
  final double ambientT;
  final double bloom;
  final double liftT;
  final bool isDark;

  const _AmbientBioPainter({
    required this.ambientT,
    required this.bloom,
    required this.liftT,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (bloom <= 0.01) return;
    final cx = size.width * 0.5;
    final cy = size.height * 0.5 - liftT * 42;
    final radius = size.width * 0.48;

    final cyanGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF00E5FF)
              .withValues(alpha: (isDark ? 0.18 : 0.11) * bloom),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
            center: Offset(cx - radius * 0.25, cy + radius * 0.12),
            radius: radius),
      );
    canvas.drawCircle(
        Offset(cx - radius * 0.25, cy + radius * 0.12), radius, cyanGlow);

    final limeGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF6DFF22)
              .withValues(alpha: (isDark ? 0.16 : 0.10) * bloom),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
            center: Offset(cx + radius * 0.25, cy - radius * 0.10),
            radius: radius),
      );
    canvas.drawCircle(
        Offset(cx + radius * 0.25, cy - radius * 0.10), radius, limeGlow);

    final motePaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 10; i++) {
      final phase = (ambientT + i * 0.1) % 1.0;
      final angle = (i / 10) * math.pi * 2 + phase * 0.8;
      final dist = radius * (0.42 + 0.34 * ((i % 3) / 2.0));
      final px = cx + math.cos(angle) * dist * 0.85;
      final py = cy + math.sin(angle) * dist * 0.72 - phase * 22;
      final alpha = math.sin(phase * math.pi) * (isDark ? 0.45 : 0.32) * bloom;
      motePaint.color =
          (i.isEven ? const Color(0xFF00E5FF) : const Color(0xFF72FF20))
              .withValues(alpha: alpha.clamp(0.0, 1.0));
      canvas.drawCircle(Offset(px, py), 2.4 + (i % 2), motePaint);
    }
  }

  @override
  bool shouldRepaint(_AmbientBioPainter oldDelegate) =>
      oldDelegate.ambientT != ambientT ||
      oldDelegate.bloom != bloom ||
      oldDelegate.liftT != liftT ||
      oldDelegate.isDark != isDark;
}

/// Draws a live cyan-to-lime curved DNA aura & pulse ring around the emblem.
class _LogoAuraPainter extends CustomPainter {
  final double sweepT;
  final double ambientT;
  final double winPulse;
  final bool isDark;

  const _LogoAuraPainter({
    required this.sweepT,
    required this.ambientT,
    required this.winPulse,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseR = size.width * 0.43;

    if (sweepT > 0.01 && sweepT < 0.99) {
      final alpha = math.sin(sweepT * math.pi) * (isDark ? 0.62 : 0.46);
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..shader = SweepGradient(
          colors: [
            const Color(0xFF00E5FF).withValues(alpha: alpha),
            const Color(0xFF19F0B8).withValues(alpha: alpha),
            const Color(0xFF78FF1C).withValues(alpha: alpha),
            const Color(0xFF00E5FF).withValues(alpha: alpha),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: baseR));

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: baseR * (0.94 + sweepT * 0.14)),
        -math.pi * 0.85,
        math.pi * 0.70 * sweepT,
        false,
        ringPaint,
      );

      final leftAng = -math.pi * 0.85 - sweepT * math.pi * 0.38;
      final rightAng = -math.pi * 0.15 + sweepT * math.pi * 0.38;
      final rSpark = baseR * 0.96;
      canvas.drawCircle(
        Offset(center.dx + math.cos(leftAng) * rSpark,
            center.dy + math.sin(leftAng) * rSpark),
        3.6,
        Paint()..color = const Color(0xFF00E5FF).withValues(alpha: alpha),
      );
      canvas.drawCircle(
        Offset(center.dx + math.cos(rightAng) * rSpark,
            center.dy + math.sin(rightAng) * rSpark),
        3.6,
        Paint()..color = const Color(0xFF78FF1C).withValues(alpha: alpha),
      );
    }

    final breath = 0.5 + 0.5 * math.sin(ambientT * math.pi * 2);
    final haloAlpha = (isDark ? 0.18 : 0.11) * (0.6 + 0.4 * breath);
    canvas.drawCircle(
      center,
      baseR * (0.98 + breath * 0.04),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF00E5FF).withValues(alpha: haloAlpha),
            const Color(0xFF78FF1C).withValues(alpha: haloAlpha),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: baseR)),
    );

    if (winPulse > 0.01 && winPulse < 0.99) {
      final pAlpha = (1.0 - winPulse) * (isDark ? 0.52 : 0.36);
      canvas.drawCircle(
        center,
        baseR * (0.95 + winPulse * 0.32),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = const Color(0xFFFFD700).withValues(alpha: pAlpha),
      );
    }
  }

  @override
  bool shouldRepaint(_LogoAuraPainter oldDelegate) =>
      oldDelegate.sweepT != sweepT ||
      oldDelegate.ambientT != ambientT ||
      oldDelegate.winPulse != winPulse ||
      oldDelegate.isDark != isDark;
}
