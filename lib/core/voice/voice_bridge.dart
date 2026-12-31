// lib/core/voice/voice_bridge.dart
// Flutter bridge to the native offline English STT engine (flavor-isolated channel).
import 'dart:async';
import 'package:flutter/services.dart';
import '../../config/app_flavor.dart';
import 'voice_models.dart';

class VoiceBridge {
  static final VoiceBridge _instance = VoiceBridge._internal();
  factory VoiceBridge() => _instance;
  VoiceBridge._internal();

  MethodChannel get _method => MethodChannel('${AppFlavor.packageId}/voice');
  EventChannel get _events =>
      EventChannel('${AppFlavor.packageId}/voice_events');

  Stream<Map<dynamic, dynamic>>? _eventStream;

  Stream<Map<dynamic, dynamic>> get events => _eventStream ??= _events
      .receiveBroadcastStream()
      .where((e) => e is Map)
      .cast<Map<dynamic, dynamic>>();

  Future<VoiceCapability> checkCapability({
    String locale = AppFlavor.defaultVoiceLocale,
  }) async {
    try {
      final res = await _method.invokeMethod<Map<dynamic, dynamic>>(
        'checkCapability',
        {'locale': locale},
      );
      if (res == null) {
        return VoiceCapability.unavailable(
          'unknown',
          'Could not inspect voice support. Use typing instead.',
        );
      }
      return VoiceCapability.fromMap(res);
    } on PlatformException catch (e) {
      return VoiceCapability.unavailable(
        e.code,
        e.message ?? 'Offline English speech unavailable. Use typing instead.',
      );
    } catch (_) {
      return VoiceCapability.unavailable(
        'unsupported_platform',
        'Voice input is available on Android devices. Use typing instead.',
      );
    }
  }

  Future<({bool ok, String message})> downloadEnglishPack({
    String locale = AppFlavor.defaultVoiceLocale,
  }) async {
    try {
      final res = await _method.invokeMethod<Map<dynamic, dynamic>>(
        'downloadEnglishPack',
        {'locale': locale},
      );
      return (
        ok: res?['ok'] == true,
        message: (res?['message'] as String?) ?? 'Download requested.',
      );
    } catch (e) {
      return (ok: false, message: 'Unable to download offline pack: $e');
    }
  }

  Future<bool> startListening({
    String locale = AppFlavor.defaultVoiceLocale,
  }) async {
    try {
      final ok = await _method.invokeMethod<bool>(
        'startListening',
        {'locale': locale},
      );
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopListening() async {
    try {
      await _method.invokeMethod('stopListening');
    } catch (_) {}
  }

  Future<void> cancelListening() async {
    try {
      await _method.invokeMethod('cancelListening');
    } catch (_) {}
  }
}
