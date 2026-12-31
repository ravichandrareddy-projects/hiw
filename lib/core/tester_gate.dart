// lib/core/tester_gate.dart
// Launch-safety gate: dev commands, Developer Center, and tester tools
// are strictly unavailable in production (HIW). Only HIW-T exposes them.
import 'package:flutter/foundation.dart';
import '../config/app_flavor.dart';
import 'app_state.dart';

class TesterGate {
  static Future<bool> isTesterMode() async {
    if (AppFlavor.isProduction) return false;
    if (kDebugMode) return true;
    try {
      return await AppState.isTesterVerified();
    } catch (_) {
      return false;
    }
  }
}
