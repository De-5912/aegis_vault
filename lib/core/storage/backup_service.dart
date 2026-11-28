import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import '../crypto/vault_envelope.dart';

class BackupService {
  /// Export the current vault envelope to an .aegis encrypted backup file
  Future<String?> exportBackup(VaultEnvelope envelope) async {
    final fileName = 'AegisVault_Backup_${DateTime.now().millisecondsSinceEpoch}.aegis';
    final bytes = Uint8List.fromList(utf8.encode(envelope.serialize()));

    final Uri? uri = await FilePicker.saveFile(
      dialogTitle: 'Export Encrypted Aegis Vault Backup',
      fileName: fileName,
      bytes: bytes,
    );

    if (uri == null) return null;
    return uri.toFilePath();
  }

  /// Pick and read an .aegis backup file
  Future<VaultEnvelope?> readBackupFile() async {
    final result = await FilePicker.pickFiles(
      dialogTitle: 'Select Aegis Vault Backup File (.aegis)',
      type: FileType.custom,
      allowedExtensions: ['aegis', 'json'],
    );

    if (result.isEmpty) return null;
    final firstPath = result.first.path;
    if (firstPath == null) return null;

    final file = File(firstPath);
    final content = await file.readAsString();
    final envelope = VaultEnvelope.deserialize(content);

    if (envelope.magic != VaultEnvelope.currentMagic) {
      throw FormatException('Invalid backup file magic header: ${envelope.magic}');
    }

    return envelope;
  }
}
