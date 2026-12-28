import 'dart:convert';
import 'dart:io';

import 'local_storage_service.dart';

import 'package:file_picker/file_picker.dart';

import '../crypto/vault_envelope.dart';

class BackupService {
  /// Export the current vault envelope to an .aegis encrypted backup file
  Future<String?> exportBackup(VaultEnvelope envelope) async {
    final fileName =
        'AegisVault_Backup_${DateTime.now().millisecondsSinceEpoch}.aegis';
    final bytes = utf8.encode(envelope.withSlot(null).serialize());

    final Uri? uri = await FilePicker.saveFile(
      dialogTitle: 'Export Encrypted Aegis Vault Backup',
      fileName: fileName,
      bytes: bytes,
    );

    if (uri == null) return null;
    return uri.toString();
  }

  /// Pick and read an .aegis backup file
  Future<VaultEnvelope?> readBackupFile() async {
    final result = await FilePicker.pickFiles(
      dialogTitle: 'Select Aegis Vault Backup File (.aegis)',
      type: Platform.isAndroid ? FileType.any : FileType.custom,
      allowedExtensions: Platform.isAndroid ? null : ['aegis', 'json'],
    );

    if (result.isEmpty) return null;
    final firstPath = result.first.path;
    if (firstPath == null) throw const FormatException('File unavailable');
    return (await LocalStorageService.readFile(File(firstPath))).withSlot(null);
  }
}
