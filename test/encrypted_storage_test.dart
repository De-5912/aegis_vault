import 'package:flutter_test/flutter_test.dart';
import 'package:aegis_vault/core/crypto/crypto_service.dart';
import 'package:aegis_vault/shared/models/bank_account_item.dart';
import 'package:aegis_vault/shared/models/vault_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final crypto = CryptoService();

  group('Encrypted Storage & Banking Extension Tests', () {
    test(
      'BankAccountItem Extended Fields Serialization & Backwards Compatibility',
      () {
        final bank = BankAccountItem(
          id: 'bank-101',
          bankName: 'HDFC Bank',
          accountHolderName: 'ALICE SMITH',
          accountNumber: '50100012345678',
          ifsc: 'HDFC0001234',
          branch: 'Mumbai Central',
          accountType: 'Savings',
          customerId: 'CUST998877',
          netBankingUserId: 'alice_hdfc',
          netBankingPassword: 'SuperNetBankingPassword123!',
        );

        final jsonMap = bank.toJson();
        expect(jsonMap['customerId'], equals('CUST998877'));
        expect(jsonMap['netBankingUserId'], equals('alice_hdfc'));
        expect(
          jsonMap['netBankingPassword'],
          equals('SuperNetBankingPassword123!'),
        );

        final restored = BankAccountItem.fromJson(jsonMap);
        expect(restored.customerId, equals('CUST998877'));
        expect(restored.netBankingUserId, equals('alice_hdfc'));
        expect(
          restored.netBankingPassword,
          equals('SuperNetBankingPassword123!'),
        );
        expect(restored.maskedNetBankingPassword, equals('••••••••'));

        // Test backwards compatibility with legacy JSON without new fields
        final legacyMap = {
          'id': 'bank-old',
          'bankName': 'Legacy Bank',
          'accountHolderName': 'OLD USER',
          'accountNumber': '111122223333',
        };
        final legacyRestored = BankAccountItem.fromJson(legacyMap);
        expect(legacyRestored.customerId, equals(''));
        expect(legacyRestored.netBankingUserId, equals(''));
        expect(legacyRestored.netBankingPassword, equals(''));
      },
    );

    test('Encrypted Record Non-Plaintext Verification', () async {
      final vek = crypto.generateRandomBytes(32);
      final vault = VaultData(
        bankAccounts: [
          BankAccountItem(
            id: 'bank-sec',
            bankName: 'Secret Global Bank',
            accountHolderName: 'CONFIDENTIAL',
            accountNumber: '998877665544',
            customerId: 'SECRET_CUST_ID',
            netBankingUserId: 'secret_user',
            netBankingPassword: 'SecretNetPassword!@#',
          ),
        ],
      );

      final payloadStr = vault.serialize();
      final encryptedMap = await crypto.encryptString(
        text: payloadStr,
        keyBytes: vek,
      );

      final cipherTextRaw = encryptedMap['cipherText']!;
      // Verify raw ciphertext string contains ZERO plaintext secrets
      expect(cipherTextRaw.contains('SecretNetPassword!@#'), isFalse);
      expect(cipherTextRaw.contains('SECRET_CUST_ID'), isFalse);
      expect(cipherTextRaw.contains('998877665544'), isFalse);

      // Decrypt and verify full integrity
      final decryptedStr = await crypto.decryptString(
        encryptedPayload: encryptedMap,
        keyBytes: vek,
      );
      final decryptedVault = VaultData.deserialize(decryptedStr);
      expect(
        decryptedVault.bankAccounts.first.netBankingPassword,
        equals('SecretNetPassword!@#'),
      );
    });
  });
}
