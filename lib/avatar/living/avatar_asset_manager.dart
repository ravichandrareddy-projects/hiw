// lib/avatar/living/avatar_asset_manager.dart
// Avatar 3D asset management. Resolution order:
//   1. Downloaded + verified cache file in app documents → `file://…`
//      (Thermion's Flutter asset loader reads file:// paths natively).
//   2. Bundled Adam or Eve in assets/avatars/ for offline use.
//   3. null → the animated placeholder renderer + a friendly hint.
//
// Set HIW_AVATAR_ASSET_BASE_URL (dart-define) to your hosting base URL
// containing `male.glb` / `female.glb`; until then downloads report
// "not configured" instead of failing. Integrity = GLB magic header +
// minimum size; version is tracked in SharedPreferences.
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'avatar_models.dart';

enum AvatarAssetSource { downloaded, bundled, none }

class AvatarAssetInfo {
  final AvatarAssetSource source;
  /// Asset path for bundled, `file://` URI for downloaded, null for none.
  final String? uri;
  final int sizeBytes;
  final String version;

  const AvatarAssetInfo({
    required this.source,
    required this.uri,
    required this.sizeBytes,
    required this.version,
  });

  String get sourceLabel => switch (source) {
        AvatarAssetSource.downloaded => 'Downloaded character pack',
        AvatarAssetSource.bundled => 'Built-in HIW character',
        AvatarAssetSource.none => 'No 3D character yet',
      };
}

class AvatarAssetManager {
  AvatarAssetManager._();
  static final AvatarAssetManager instance = AvatarAssetManager._();

  /// e.g. --dart-define=HIW_AVATAR_ASSET_BASE_URL=https://…/avatars
  static const remoteBaseUrl =
      String.fromEnvironment('HIW_AVATAR_ASSET_BASE_URL', defaultValue: '');

  static bool get downloadConfigured => remoteBaseUrl.trim().isNotEmpty;

  String _versionKey(AvatarGender g) => 'livingAvatarAssetVersion_${g.name}';

  Future<Directory> _cacheDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/avatars');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<File> _cacheFile(AvatarGender g) async =>
      File('${(await _cacheDir()).path}/${g.fileName}');

  /// A cached file is only trusted when it exists and smells like a GLB
  /// (magic `glTF` + sane size). Corrupt leftovers are deleted on sight.
  Future<File?> validCachedFile(AvatarGender g) async {
    try {
      final f = await _cacheFile(g);
      if (!await f.exists()) return null;
      final len = await f.length();
      if (len < 1024) {
        await f.delete();
        return null;
      }
      final head = await f.openRead(0, 4).first;
      if (head.length < 4 ||
          head[0] != 0x67 || // g
          head[1] != 0x6C || // l
          head[2] != 0x54 || // T
          head[3] != 0x46) {
        // F
        await f.delete();
        return null;
      }
      return f;
    } catch (_) {
      return null;
    }
  }

  Future<AvatarAssetInfo> resolve(AvatarGender g) async {
    final cached = await validCachedFile(g);
    if (cached != null) {
      final prefs = await SharedPreferences.getInstance();
      return AvatarAssetInfo(
        source: AvatarAssetSource.downloaded,
        uri: 'file://${cached.path}',
        sizeBytes: await cached.length(),
        version: prefs.getString(_versionKey(g)) ?? 'cached',
      );
    }
    try {
      final data = await rootBundle.load(g.bundledAsset);
      return AvatarAssetInfo(
        source: AvatarAssetSource.bundled,
        uri: g.bundledAsset,
        sizeBytes: data.lengthInBytes,
        version: 'bundled-2',
      );
    } catch (_) {
      return const AvatarAssetInfo(
          source: AvatarAssetSource.none, uri: null, sizeBytes: 0, version: '');
    }
  }

  /// Downloads with progress + one automatic retry. Writes to a `.part`
  /// file first and only promotes it after the GLB header verifies, so a
  /// dropped connection can never poison the cache.
  Future<AvatarAssetInfo> download(
    AvatarGender g, {
    void Function(double progress)? onProgress,
    int maxAttempts = 2,
  }) async {
    if (!downloadConfigured) {
      throw const AvatarAssetException(
          'Downloads aren’t configured yet. Place your character at '
          'assets/avatars/ (male.glb / female.glb), or set '
          'HIW_AVATAR_ASSET_BASE_URL when hosting the packs.');
    }
    final url = '${remoteBaseUrl.replaceAll(RegExp(r'/$'), '')}/${g.fileName}';
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final dir = await _cacheDir();
        final part = File('${dir.path}/${g.fileName}.part');
        final req = http.Request('GET', Uri.parse(url));
        final resp = await req.send().timeout(const Duration(seconds: 60));
        if (resp.statusCode != 200) {
          throw AvatarAssetException(
              'Download failed (HTTP ${resp.statusCode}). Check your connection and try again.');
        }
        final total = resp.contentLength ?? 0;
        final sink = part.openWrite();
        var received = 0;
        await for (final chunk in resp.stream) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) onProgress?.call((received / total).clamp(0.0, 1.0));
        }
        await sink.flush();
        await sink.close();
        final bytes = await part.readAsBytes();
        if (!_isGlb(bytes)) {
          await part.delete();
          throw const AvatarAssetException(
              'Downloaded file isn’t a valid GLB character. Nothing was changed.');
        }
        final target = await _cacheFile(g);
        if (await target.exists()) await target.delete();
        await part.rename(target.path);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_versionKey(g), 'dl-${DateTime.now().millisecondsSinceEpoch}');
        return await resolve(g);
      } catch (e) {
        if (e is AvatarAssetException && attempt == maxAttempts) rethrow;
      }
    }
    throw AvatarAssetException(
        'Download failed after $maxAttempts attempts. You can keep using the built-in character offline.');
  }

  static bool _isGlb(Uint8List b) =>
      b.length >= 1024 &&
      b[0] == 0x67 && b[1] == 0x6C && b[2] == 0x54 && b[3] == 0x46;

  Future<void> clearCache(AvatarGender g) async {
    try {
      final f = await _cacheFile(g);
      if (await f.exists()) await f.delete();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_versionKey(g));
    } catch (_) {}
  }
}

class AvatarAssetException implements Exception {
  final String message;
  const AvatarAssetException(this.message);
  @override
  String toString() => message;
}
