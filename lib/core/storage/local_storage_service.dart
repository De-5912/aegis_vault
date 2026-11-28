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
    final tempFile = File('${file.path}.tmp');

    // Phase 5: Secure Local Storage Atomic Writes
    // Write securely to a temporary file first
    await tempFile.writeAsString(envelope.serialize(), flush: true);

    // If writing succeeds, atomically swap it with the actual vault file
    if (await file.exists()) {
      final backupFile = File('${file.path}.bak');
      await file.rename(backupFile.path);
      await tempFile.rename(file.path);
      await backupFile.delete(); // Delete the old version only after success
    } else {
      await tempFile.rename(file.path);
    }
  }

  Future<VaultEnvelope?> loadEnvelope() async {
    final file = await _getVaultFile();
    
    // Check for incomplete atomic rename recovery
    final tempFile = File('${file.path}.tmp');
    final backupFile = File('${file.path}.bak');
    
    if (!await file.exists() && await backupFile.exists()) {
        await backupFile.rename(file.path); // Recover from failed rename
    }

    if (!await file.exists()) return null;
    
    // Cleanup dangling temp files from crashes
    if (await tempFile.exists()) {
       await tempFile.delete();
    }
    
    final content = await file.readAsString();
    if (content.trim().isEmpty) return null;
    
    try {
      return VaultEnvelope.deserialize(content);
    } catch (e) {
      // If primary parsing fails but we have a backup file (extremely rare if we swapped correctly),
      // we could fallback, but usually we just fail safely here.
      throw Exception('Vault envelope is corrupted.');
    }
  }

  Future<void> wipeVaultFile() async {
    final file = await _getVaultFile();
    final tempFile = File('${file.path}.tmp');
    final backupFile = File('${file.path}.bak');

    if (await file.exists()) await file.delete();
    if (await tempFile.exists()) await tempFile.delete();
    if (await backupFile.exists()) await backupFile.delete();
  }
}
