import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;

/// Mirrors `<pack>.manifest.json` written by tools/build_pack.py.
final class PackManifest {
  const PackManifest({required this.packId, required this.version, required this.schemaVersion, required this.file, required this.sha256Hex, required this.bytes, this.includeDrafts = false, this.events = const []});

  factory PackManifest.fromJson(Map<String, Object?> j) => PackManifest(
        packId: j['pack_id']! as String,
        version: j['version']! as String,
        schemaVersion: j['schema_version']! as int,
        file: j['file']! as String,
        sha256Hex: j['sha256']! as String,
        bytes: j['bytes']! as int,
        includeDrafts: j['include_drafts'] as bool? ?? false,
        events: [for (final e in (j['events'] as List<Object?>? ?? const [])) e! as String],
      );

  static PackManifest parse(String s) => PackManifest.fromJson(jsonDecode(s) as Map<String, Object?>);

  final String packId;
  final String version;
  final int schemaVersion;
  final String file;
  final String sha256Hex;
  final int bytes;
  final bool includeDrafts;
  final List<String> events;

  /// Highest content schema this app build can read. Packs above it are ignored, never opened.
  static const supportedSchemaVersion = 2; // v2: scenes.art

  bool get isSupported => schemaVersion <= supportedSchemaVersion;

  /// Verify a downloaded file BEFORE swapping it in. Never open an unverified pack.
  Future<bool> verify(File f) async {
    if (await f.length() != bytes) return false;
    final digest = await crypto.sha256.bind(f.openRead()).first;
    return digest.toString() == sha256Hex;
  }
}
