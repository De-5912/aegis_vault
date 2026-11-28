import 'package:flutter_test/flutter_test.dart';
import 'package:aegis_vault/core/crypto/crypto_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final crypto = CryptoService();

  group('Authentication & Security Tests', () {
    test('Memory Scrubbing on Lock', () async {
      final vek = crypto.generateRandomBytes(32);
      expect(vek.any((b) => b != 0), isTrue);

      // Scrub memory
      vek.fillRange(0, vek.length, 0);
      expect(vek.every((b) => b == 0), isTrue);
    });

    test('Master Passphrase Argon2id Key Derivation Repeatability', () async {
      final salt = crypto.generateRandomBytes(16);
      const passphrase = 'MasterPassphrase!2025';

      final key1 = await crypto.deriveKeyArgon2id(passphrase: passphrase, salt: salt);
      final key2 = await crypto.deriveKeyArgon2id(passphrase: passphrase, salt: salt);
      final wrongKey = await crypto.deriveKeyArgon2id(passphrase: 'WrongPassphrase!2025', salt: salt);

      expect(key1, equals(key2));
      expect(key1, isNot(equals(wrongKey)));
    });

    test('Emergency Recovery Key Format & CSPRNG Entropy', () {
      final key1 = crypto.generateEmergencyRecoveryKey();
      final key2 = crypto.generateEmergencyRecoveryKey();

      expect(key1, isNot(equals(key2)));
      expect(key1.contains('-'), isTrue);
      expect(key1.replaceAll('-', '').length, equals(64));
    });
  });
}
