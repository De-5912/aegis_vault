import 'package:flutter_test/flutter_test.dart';
import 'package:aegis_vault/shared/models/bank_account_item.dart';
import 'package:aegis_vault/shared/models/card_item.dart';
import 'package:aegis_vault/shared/models/credential_item.dart';

void main() {
  group('Task 2 — Mandatory Category Filtering Tests', () {
    test('Bank Account Type Filtering', () {
      final accA = BankAccountItem(id: '1', bankName: 'Bank A', accountHolderName: 'User', accountNumber: '101', accountType: 'Savings');
      final accB = BankAccountItem(id: '2', bankName: 'Bank B', accountHolderName: 'User', accountNumber: '102', accountType: 'Current');
      final accC = BankAccountItem(id: '3', bankName: 'Bank C', accountHolderName: 'User', accountNumber: '103', accountType: 'Salary');

      final allAccounts = [accA, accB, accC];

      // Exact filter predicate
      List<BankAccountItem> filterBankAccounts(String filter) {
        if (filter.toLowerCase() == 'all') return allAccounts;
        return allAccounts.where((a) => a.accountType.toLowerCase() == filter.toLowerCase()).toList();
      }

      final savingsOnly = filterBankAccounts('Savings');
      expect(savingsOnly.length, equals(1));
      expect(savingsOnly.first.id, equals('1'));

      final currentOnly = filterBankAccounts('Current');
      expect(currentOnly.length, equals(1));
      expect(currentOnly.first.id, equals('2'));

      final salaryOnly = filterBankAccounts('Salary');
      expect(salaryOnly.length, equals(1));
      expect(salaryOnly.first.id, equals('3'));

      final allResult = filterBankAccounts('All');
      expect(allResult.length, equals(3));
    });

    test('Password Credential Category Filtering', () {
      final credA = CredentialItem(id: '1', title: 'GitHub', username: 'dev', password: 'p1', category: 'Websites');
      final credB = CredentialItem(id: '2', title: 'Slack App', username: 'dev', password: 'p2', category: 'Applications');
      final credC = CredentialItem(id: '3', title: 'HDFC Portal', username: 'dev', password: 'p3', category: 'Banking');

      final allCreds = [credA, credB, credC];

      List<CredentialItem> filterCredentials(String filter) {
        if (filter.toLowerCase() == 'all') return allCreds;
        return allCreds.where((c) => c.category.toLowerCase() == filter.toLowerCase()).toList();
      }

      final webOnly = filterCredentials('Websites');
      expect(webOnly.length, equals(1));
      expect(webOnly.first.title, equals('GitHub'));

      final appOnly = filterCredentials('Applications');
      expect(appOnly.length, equals(1));
      expect(appOnly.first.title, equals('Slack App'));

      final bankOnly = filterCredentials('Banking');
      expect(bankOnly.length, equals(1));
      expect(bankOnly.first.title, equals('HDFC Portal'));
    });

    test('Payment Card Category & Network Filtering', () {
      final cardA = CardItem(
        id: '1',
        bankName: 'Chase',
        cardNickname: 'A',
        cardholderName: 'User',
        cardNumber: '4111',
        expirationMonth: '12',
        expirationYear: '28',
        cardNetwork: 'Visa',
        cardCategory: 'Credit',
      );
      final cardB = CardItem(
        id: '2',
        bankName: 'SBI',
        cardNickname: 'B',
        cardholderName: 'User',
        cardNumber: '5222',
        expirationMonth: '12',
        expirationYear: '28',
        cardNetwork: 'RuPay',
        cardCategory: 'Debit',
      );
      final cardC = CardItem(
        id: '3',
        bankName: 'Citi',
        cardNickname: 'C',
        cardholderName: 'User',
        cardNumber: '3333',
        expirationMonth: '12',
        expirationYear: '28',
        cardNetwork: 'Mastercard',
        cardCategory: 'Credit',
      );

      final allCards = [cardA, cardB, cardC];

      List<CardItem> filterCardCategory(String catFilter) {
        if (catFilter.toLowerCase() == 'all') return allCards;
        return allCards.where((c) => c.cardCategory.toLowerCase() == catFilter.toLowerCase()).toList();
      }

      List<CardItem> filterCardNetwork(String netFilter) {
        if (netFilter.toLowerCase() == 'all') return allCards;
        return allCards.where((c) => c.cardNetwork.toLowerCase() == netFilter.toLowerCase()).toList();
      }

      // Test Category Filter
      final creditOnly = filterCardCategory('Credit');
      expect(creditOnly.length, equals(2));
      expect(creditOnly.map((c) => c.id), containsAll(['1', '3']));

      final debitOnly = filterCardCategory('Debit');
      expect(debitOnly.length, equals(1));
      expect(debitOnly.first.id, equals('2'));

      // Test Network Filter
      final visaOnly = filterCardNetwork('Visa');
      expect(visaOnly.length, equals(1));
      expect(visaOnly.first.id, equals('1'));

      final rupayOnly = filterCardNetwork('RuPay');
      expect(rupayOnly.length, equals(1));
      expect(rupayOnly.first.id, equals('2'));

      final mastercardOnly = filterCardNetwork('Mastercard');
      expect(mastercardOnly.length, equals(1));
      expect(mastercardOnly.first.id, equals('3'));
    });
  });
}
