import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';

/// Preloads and caches the DayTrace Aurora FragmentProgram
/// so scanning animation starts instantly with zero hitch.
class AuroraShaderService {
  static ui.FragmentProgram? program;
  static bool hasTriedLoading = false;

  static Future<void> preload() async {
    if (hasTriedLoading && program != null) return;
    hasTriedLoading = true;
    try {
      program = await ui.FragmentProgram.fromAsset('shaders/aurora_analysis.frag');
      debugPrint('🌌 DayTrace Aurora shader preloaded successfully!');
    } catch (e) {
      debugPrint('⚠️ Aurora shader preload: $e');
    }
  }
}
