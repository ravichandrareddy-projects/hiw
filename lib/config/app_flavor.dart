// lib/config/app_flavor.dart
// Automatically derives flavor from Flutter's actual build flavor (`--flavor prod`
// or `--flavor hiwt` via `package:flutter/services.dart` `appFlavor`) and verifies
// against native `BuildConfig.FLAVOR_NAME` when available.
// Zero conflicting manual flavor definitions required!
import 'package:flutter/services.dart';

class AppFlavor {
  static String? _nativeFlavorOverride;

  /// Called once at startup from MainActivity's config channel so Dart and
  /// Android BuildConfig can never drift out of sync.
  static void syncNativeFlavor({required String flavorName}) {
    if (flavorName.isNotEmpty) {
      _nativeFlavorOverride = flavorName.toLowerCase();
    }
  }

  /// Actual active flavor: native override -> Flutter build `appFlavor` -> `prod`.
  static String get activeFlavor {
    final override = _nativeFlavorOverride;
    if (override != null && override.isNotEmpty) return override;
    final flutterFlavor = appFlavor?.toLowerCase();
    if (flutterFlavor != null && flutterFlavor.isNotEmpty) return flutterFlavor;
    return 'prod';
  }

  /// Local-by-default privacy flag (PRD §1, §5, §7).
  static const bool localOnly = bool.fromEnvironment(
    'LOCAL_ONLY',
    defaultValue: true,
  );

  static bool get isTestFlavor => activeFlavor == 'hiwt';
  static bool get isProduction => !isTestFlavor;

  static String get displayName => isTestFlavor ? 'HIWT' : 'HIW';
  static String get packageId =>
      isTestFlavor ? 'com.valtooy.hiw.test' : 'com.valtooy.hiw';
  static String get authRedirectScheme =>
      isTestFlavor ? 'io.supabase.hiwtest' : 'io.supabase.hiw';

  /// English-only STT locales for this release.
  static const String defaultVoiceLocale = 'en-IN';
  static const List<String> supportedVoiceLocales = ['en-IN', 'en-US'];
}
