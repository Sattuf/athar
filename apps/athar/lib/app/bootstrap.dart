import 'dart:io';

import 'package:athar_content/athar_content.dart';
import 'package:athar_core/athar_core.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' show Database;

import 'user_data.dart';

/// Everything the app needs, built once at start (composition root).
final class AppServices {
  const AppServices({required this.content, required this.user, required this.draftContent, required this.problems});
  final ContentRepository content;
  final UserData user;

  /// True when an opened pack was built with --include-drafts (debug only): the app shows the preview banner.
  final bool draftContent;

  /// Packs that were refused or could not be installed (shown on the About screen, never as a crash).
  final List<String> problems;
}

/// Bundled packs are installed through [PackInstaller] (ADR-0008 §3), then opened read-only.
/// A release build refuses draft packs; with no approved pack the app shows «لا محتوى معتمد بعد».
Future<AppServices> bootstrap({AssetBundle? bundle, Directory? supportDir}) async {
  final assets = bundle ?? rootBundle;
  final support = supportDir ?? await getApplicationSupportDirectory();
  final db = UserDatabase(NativeDatabase.createInBackground(File(p.join(support.path, 'user.db'))));
  final repos = DriftUserRepositories(db);
  final installer = PackInstaller(
    packsDir: Directory(p.join(support.path, 'packs')),
    store: _InstalledPackStoreAdapter(repos),
    allowDrafts: !kReleaseMode,
  );

  final problems = <String>[];
  final manifest = await AssetManifest.loadFromAssetBundle(assets);
  for (final asset in manifest.listAssets().where((a) => a.startsWith('assets/packs/') && a.endsWith('.manifest.json'))) {
    try {
      final m = PackManifest.parse(await assets.loadString(asset));
      // The asset name is rebuilt from validated fields; manifest.file must agree with it.
      final expected = '${m.packId}-${m.version}.db';
      if (m.file != expected) {
        problems.add('${m.packId}: file name ${m.file} != $expected');
        continue;
      }
      final bytes = (await assets.load('assets/packs/$expected')).buffer.asUint8List();
      final r = await installer.installBundled(m, bytes);
      if (r case Err(:final failure)) problems.add(failure.debugMessage);
    } on Object catch (e) {
      problems.add('$asset: $e');
    }
  }

  var packs = <String, Database>{};
  switch (await installer.openInstalled()) {
    case Ok(:final value):
      packs = value;
    case Err(:final failure):
      problems.add(failure.debugMessage);
  }
  return AppServices(
    content: SqliteContentRepository(packs),
    user: UserData.fromDrift(repos),
    draftContent: PackInstaller.hasDrafts(packs.values),
    problems: problems,
  );
}

final class _InstalledPackStoreAdapter implements InstalledPackStore {
  _InstalledPackStoreAdapter(this._r);
  final InstalledPacksRepository _r;

  InstalledPackRecord _rec(InstalledPackInfo i) => InstalledPackRecord(
      packId: i.packId, version: i.version, schemaVersion: i.schemaVersion, fileName: i.fileName, sha256: i.sha256, bytes: i.bytes, installedAt: i.installedAt);

  @override
  Future<InstalledPackRecord?> get(String packId) async {
    final i = await _r.installed(packId);
    return i == null ? null : _rec(i);
  }

  @override
  Future<List<InstalledPackRecord>> all() async => (await _r.allInstalled()).map(_rec).toList();

  @override
  Future<void> put(InstalledPackRecord r) => _r.saveInstalled(InstalledPackInfo(
      packId: r.packId, version: r.version, schemaVersion: r.schemaVersion, fileName: r.fileName, sha256: r.sha256, bytes: r.bytes, installedAt: r.installedAt));
}
