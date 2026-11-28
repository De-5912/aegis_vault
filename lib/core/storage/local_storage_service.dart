import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../crypto/vault_envelope.dart';

class LocalStorageService {
  static const String _vaultFileName = 'aegis_vault.db';

  Future<File> _getVaultFile() async {
    final dir = await getApplicationDocumentsDirectory();
    final aegisDir = Directory(p.join(dir.path, 'AegisVault'));
    if (!await aegisDir.exists()) {
      await aegisDir.create(recursive: true);
    }
    return File(p.join(aegisDir.path, _vaultFileName));
  }

  Future<bool> hasVaultFile() async {
    final file = await _getVaultFile();
    return await file.exists() && (await file.length()) > 0;
  }

  Future<void> saveEnvelope(VaultEnvelope envelope) async {
    final file = await _getVaultFile();
    await file.writeAsString(envelope.serialize(), flush: true);
  }

  Future<VaultEnvelope?> loadEnvelope() async {
    final file = await _getVaultFile();
    if (!await file.exists()) return null;
    final content = await file.readAsString();
    if (content.trim().isEmpty) return null;
    return VaultEnvelope.deserialize(content);
  }

  Future<void> wipeVaultFile() async {
    final file = await _getVaultFile();
    if (await file.exists()) {
      await file.delete();
    }
  }
}
