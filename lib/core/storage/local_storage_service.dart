import 'dart:io';
import 'dart:convert';

import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../crypto/vault_envelope.dart';

class LocalStorageService {
  LocalStorageService({this.directory});
  final Directory? directory;
  late final Future<File> _file = _locate();
  Future<void> _tail = Future.value();

  Future<File> _locate() async {
    final dir =
        directory ??
        Directory(
          p.join((await getApplicationDocumentsDirectory()).path, 'AegisVault'),
        );
    final original = File(p.join(dir.path, 'aegis_vault.db'));
    if (directory == null && Platform.isWindows) {
      final support = await getApplicationSupportDirectory();
      final private = File(p.join(support.path, 'aegis_vault.db'));
      if (await _exists(private) || !await _exists(original)) return private;
    }
    await dir.create(recursive: true);
    return original;
  }

  File _side(File file, String suffix) => File('${file.path}.$suffix');
  Future<bool> _exists(File file) async =>
      await file.exists() ||
      await _side(file, 'bak').exists() ||
      await _side(file, 'tmp').exists();
  Future<bool> hasVaultFile() async => _exists(await _file);

  static Future<VaultEnvelope> readFile(File file) async {
    if (await file.length() > VaultEnvelope.maxBytes) {
      throw const FormatException('File too large');
    }
    final content = await file
        .openRead(0, VaultEnvelope.maxBytes + 1)
        .transform(utf8.decoder)
        .join();
    return VaultEnvelope.deserialize(content);
  }

  Future<File?> _active(File file) async {
    for (final candidate in [file, _side(file, 'bak'), _side(file, 'tmp')]) {
      if (await candidate.exists()) return candidate;
    }
    return null;
  }

  Future<VaultEnvelope?> loadEnvelope() async {
    await _tail;
    final live = await _active(await _file);
    return live == null ? null : readFile(live);
  }

  Future<VaultEnvelope?> previous() async {
    await _tail;
    final previous = _side(await _file, 'bak');
    return await previous.exists() ? readFile(previous) : null;
  }

  Future<void> _serialize(Future<void> Function(File) work) {
    final job = _tail.then((_) async {
      final file = await _file;
      final guard = await _side(file, 'lock').open(mode: FileMode.append);
      try {
        await guard.lock();
        await work(file);
      } finally {
        await guard.close();
      }
    });
    _tail = job.catchError((Object _) {});
    return job;
  }

  Future<void> _writeChecked(File target, String value) async {
    if (utf8.encode(value).length > VaultEnvelope.maxBytes) {
      throw const FormatException('Vault too large');
    }
    await target.writeAsString(value, flush: true);
    final read = await target.readAsString();
    if (read != value) {
      throw const FileSystemException('Vault verification failed');
    }
    VaultEnvelope.deserialize(read);
  }

  Future<void> saveEnvelope(
    VaultEnvelope envelope, {
    VaultEnvelope? expected,
    bool creating = false,
    bool recovering = false,
    bool requireDamaged = false,
    void Function()? beforeCommit,
  }) => _serialize((file) async {
    envelope.validate();
    final live = await _active(file);
    if (creating && live != null) throw StateError('Vault exists');
    if (expected != null &&
        (live == null ||
            (await readFile(live)).serialize() != expected.serialize())) {
      throw StateError('Vault changed on disk. Lock and reopen.');
    }
    if (requireDamaged) {
      if (live == null) throw StateError('Vault disappeared');
      try {
        await readFile(live);
        throw StateError('Unlock the existing vault first');
      } on FormatException {
        // Explicit disaster recovery. Preserve the original bytes below.
      }
    }
    final backup = _side(file, 'bak');
    final temp = _side(file, 'tmp');
    // Never truncate a lone temp file left by a previous version.
    if (live?.path == temp.path) await temp.rename(file.path);
    // Keep an interrupted first write distinct from the v1 recovery file.
    final staged = _side(file, 'writing');
    await _writeChecked(staged, envelope.serialize());
    if (await file.exists()) {
      if (recovering) {
        // Keep both the selected backup and the damaged or newer primary.
        await file.copy(
          '${file.path}.saved.${DateTime.now().microsecondsSinceEpoch}',
        );
      } else {
        final stage = _side(file, 'previous');
        final original = await readFile(file);
        await _writeChecked(stage, original.serialize());
        await stage.rename(backup.path);
      }
    }
    beforeCommit?.call();
    await staged.rename(file.path);
    // Do not report a failed commit if cleaning a stale v1 temp file fails.
    try {
      if (await temp.exists()) await temp.delete();
    } on FileSystemException {
      // The active vault has precedence over this encrypted remnant.
    }
  });

  Future<void> wipeVaultFile(VaultEnvelope expected) => _serialize((
    file,
  ) async {
    final active = await _active(file);
    if (active == null ||
        (await readFile(active)).serialize() != expected.serialize()) {
      throw StateError('Refusing to erase a different vault');
    }
    for (final f in [
      _side(file, 'writing'),
      _side(file, 'previous'),
      _side(file, 'tmp'),
      _side(file, 'bak'),
      ...await file.parent
          .list()
          .where((e) => e is File && e.path.startsWith('${file.path}.saved.'))
          .toList(),
      file,
    ]) {
      if (await f.exists()) await f.delete();
    }
  });
}
