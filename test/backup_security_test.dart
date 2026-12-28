import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:aegis_vault/core/crypto/crypto_service.dart';
import 'package:aegis_vault/core/crypto/vault_envelope.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final crypto = CryptoService();

  group('Backup & Recovery Security Tests', () {
    test('Cross-Device Backup Encryption & Recovery Key Unwrapping', () async {
      const masterPassphrase = 'MasterPassphrase!2025';
      final vek = crypto.generateRandomBytes(32);
      final masterSalt = crypto.generateRandomBytes(16);

      final masterKey = await crypto.deriveKeyArgon2id(
        passphrase: masterPassphrase,
        salt: masterSalt,
      );

      final wrappedMaster = await crypto.wrapKey(
        vek: vek,
        wrappingKey: masterKey,
      );

      final recKey = crypto.generateEmergencyRecoveryKey();
      final recSalt = crypto.generateRandomBytes(16);
      final recKeyBytes = await crypto.deriveKeyArgon2id(
        passphrase: recKey,
        salt: recSalt,
      );
      final wrappedRec = await crypto.wrapKey(
        vek: vek,
        wrappingKey: recKeyBytes,
      );
      wrappedRec['salt'] = base64Encode(recSalt);

      final payloadMap = await crypto.encryptString(
        text: '{"credentials":[]}',
        keyBytes: vek,
      );

      final envelope = VaultEnvelope(
        version: 1,
        magic: VaultEnvelope.currentMagic,
        kdf: {
          'algorithm': 'Argon2id',
          'salt': base64Encode(masterSalt),
          'memoryKb': 65536,
          'iterations': 3,
          'parallelism': 1,
        },
        wrappedVekMaster: wrappedMaster,
        wrappedVekRecovery: wrappedRec,
        encryptedPayload: payloadMap,
        createdIso: DateTime.now().toIso8601String(),
        updatedIso: DateTime.now().toIso8601String(),
      );

      // Serialize backup
      final serializedBackup = envelope.serialize();
      expect(serializedBackup.contains('AEGIS_VAULT_V1'), isTrue);

      // Restore on simulated new device
      final importedEnvelope = VaultEnvelope.deserialize(serializedBackup);

      // Decrypt using Master Passphrase on new device
      final newDevSalt = base64Decode(importedEnvelope.kdf['salt'] as String);
      final newDevMasterKey = await crypto.deriveKeyArgon2id(
        passphrase: masterPassphrase,
        salt: newDevSalt,
      );
      final restoredVekMaster = await crypto.unwrapKey(
        wrappedPayload: importedEnvelope.wrappedVekMaster,
        wrappingKey: newDevMasterKey,
      );
      expect(restoredVekMaster, equals(vek));

      // Decrypt using Recovery Key on new device
      final newDevRecSalt = base64Decode(
        importedEnvelope.wrappedVekRecovery!['salt'] as String,
      );
      final newDevRecKeyBytes = await crypto.deriveKeyArgon2id(
        passphrase: recKey,
        salt: newDevRecSalt,
      );
      final restoredVekRec = await crypto.unwrapKey(
        wrappedPayload: importedEnvelope.wrappedVekRecovery!,
        wrappingKey: newDevRecKeyBytes,
      );
      expect(restoredVekRec, equals(vek));
    });

    test('Parser rejects a wrong backup header', () async {
      final envelope = VaultEnvelope(
        version: 1,
        magic: 'INVALID_MAGIC',
        kdf: {},
        wrappedVekMaster: {},
        encryptedPayload: {},
        createdIso: '',
        updatedIso: '',
      );

      expect(
        () => VaultEnvelope.deserialize(envelope.serialize()),
        throwsFormatException,
      );
    });
  });
}
