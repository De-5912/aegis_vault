import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:aegis_vault/core/crypto/crypto_service.dart';
import 'package:aegis_vault/core/crypto/password_generator.dart';
import 'package:aegis_vault/shared/models/vault_data.dart';
import 'package:aegis_vault/shared/models/credential_item.dart';
import 'package:aegis_vault/shared/models/card_item.dart';
import 'package:aegis_vault/shared/models/bank_account_item.dart';
import 'package:aegis_vault/shared/models/secure_note_item.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final crypto = CryptoService();

  group('Cryptographic Engine & Envelope Tests', () {
    test('AES-256-GCM Encryption and Decryption', () async {
      final key = crypto.generateRandomBytes(32);
      const plaintext = 'Super Secret Vault Data 123!@#';

      final encrypted = await crypto.encryptString(
        text: plaintext,
        keyBytes: key,
      );
      expect(encrypted.containsKey('cipherText'), isTrue);
      expect(encrypted.containsKey('nonce'), isTrue);
      expect(encrypted.containsKey('mac'), isTrue);

      final decrypted = await crypto.decryptString(
        encryptedPayload: encrypted,
        keyBytes: key,
      );
      expect(decrypted, equals(plaintext));
    });

    test('Corrupted Ciphertext / Mac Rejection', () async {
      final key = crypto.generateRandomBytes(32);
      final encrypted = await crypto.encryptString(
        text: 'Secret',
        keyBytes: key,
      );

      final tampered = Map<String, String>.from(encrypted);
      tampered['mac'] = base64Encode(List<int>.filled(16, 0)); // Tamper MAC

      expect(
        () async => await crypto.decryptString(
          encryptedPayload: tampered,
          keyBytes: key,
        ),
        throwsA(anything),
      );
    });

    test('Argon2id Key Derivation & Key Wrapping', () async {
      final salt = crypto.generateRandomBytes(16);
      final vek = crypto.generateRandomBytes(32);

      final derivedKey1 = await crypto.deriveKeyArgon2id(
        passphrase: 'MasterPassphrase!2025',
        salt: salt,
      );
      final derivedKey2 = await crypto.deriveKeyArgon2id(
        passphrase: 'MasterPassphrase!2025',
        salt: salt,
      );
      final wrongKey = await crypto.deriveKeyArgon2id(
        passphrase: 'WrongPassphrase',
        salt: salt,
      );

      expect(derivedKey1, equals(derivedKey2));
      expect(derivedKey1, isNot(equals(wrongKey)));

      // Key wrapping test
      final wrapped = await crypto.wrapKey(vek: vek, wrappingKey: derivedKey1);
      final unwrapped = await crypto.unwrapKey(
        wrappedPayload: wrapped,
        wrappingKey: derivedKey1,
      );
      expect(unwrapped, equals(vek));

      // Wrong key unwrap failure
      expect(
        () async => await crypto.unwrapKey(
          wrappedPayload: wrapped,
          wrappingKey: wrongKey,
        ),
        throwsA(anything),
      );
    });

    test('Emergency Recovery Key Generation and Unwrapping', () async {
      final recKey = crypto.generateEmergencyRecoveryKey();
      expect(recKey.length, equals(71)); // 64 hex chars + 7 hyphens

      final recSalt = crypto.generateRandomBytes(16);
      final recKeyBytes = await crypto.deriveKeyArgon2id(
        passphrase: recKey,
        salt: recSalt,
      );

      final vek = crypto.generateRandomBytes(32);
      final wrappedRec = await crypto.wrapKey(
        vek: vek,
        wrappingKey: recKeyBytes,
      );

      final unwrappedVek = await crypto.unwrapKey(
        wrappedPayload: wrappedRec,
        wrappingKey: recKeyBytes,
      );
      expect(unwrappedVek, equals(vek));
    });
  });

  group('Password & Passphrase Generator Tests', () {
    test('Password Generation & Entropy Calculation', () {
      final password = PasswordGenerator.generatePassword(
        const PasswordGeneratorOptions(
          length: 20,
          includeSymbols: true,
          includeDigits: true,
        ),
      );
      expect(password.length, equals(20));

      final entropy = PasswordGenerator.calculateEntropy(password);
      expect(entropy, greaterThan(60.0));
      expect(
        PasswordGenerator.getStrengthLabel(entropy),
        equals('Very Strong'),
      );
    });

    test('Passphrase Diceware Generation', () {
      final passphrase = PasswordGenerator.generatePassphrase(
        wordCount: 5,
        separator: '-',
      );
      final words = passphrase.split('-');
      expect(words.length, equals(5));
    });
  });

  group('Vault Data Serialization Tests', () {
    test('VaultData Full Model Roundtrip', () {
      final vault = VaultData(
        credentials: [
          CredentialItem(
            id: 'cred-1',
            title: 'GitHub',
            username: 'dev@aegisvault.com',
            password: 'SuperSecretPassword123!',
            website: 'https://github.com',
          ),
        ],
        cards: [
          CardItem(
            id: 'card-1',
            bankName: 'Chase',
            cardNickname: 'Sapphire Preferred',
            cardholderName: 'JOHN DOE',
            cardNumber: '4111111111111234',
            expirationMonth: '12',
            expirationYear: '28',
            cardNetwork: 'Visa',
            cardCategory: 'Credit',
          ),
        ],
        bankAccounts: [
          BankAccountItem(
            id: 'bank-1',
            bankName: 'Bank of America',
            accountHolderName: 'JOHN DOE',
            accountNumber: '9876543210',
            ifsc: 'BOFA0001',
          ),
        ],
        notes: [
          SecureNoteItem(
            id: 'note-1',
            title: 'Server Root Key',
            content: 'ssh-rsa AAAAB3NzaC1yc2E...',
          ),
        ],
      );

      final jsonStr = vault.serialize();
      final deserialized = VaultData.deserialize(jsonStr);

      expect(deserialized.credentials.length, equals(1));
      expect(deserialized.credentials.first.title, equals('GitHub'));
      expect(deserialized.cards.first.cardNumber, equals('4111111111111234'));
      expect(
        deserialized.cards.first.maskedCardNumber,
        equals('•••• •••• •••• 1234'),
      );
      expect(
        deserialized.bankAccounts.first.maskedAccountNumber,
        equals('••••••••3210'),
      );
      expect(deserialized.notes.first.title, equals('Server Root Key'));
    });
  });
}
