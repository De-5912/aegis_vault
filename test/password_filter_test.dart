import 'package:flutter_test/flutter_test.dart';
import 'package:aegis_vault/shared/models/credential_item.dart';

void main() {
  group('Mission 1 — Password Manager Filter Exactness Tests', () {
    final crunchyroll = CredentialItem(id: '1', title: 'Crunchyroll', username: 'anime_fan', password: 'pass1', category: 'Websites');
    final steam = CredentialItem(id: '2', title: 'Steam', username: 'gamer', password: 'pass2', category: 'Applications');
    final testBank = CredentialItem(id: '3', title: 'TestBank', username: 'user_bank', password: 'pass3', category: 'Banking');
    final exampleMail = CredentialItem(id: '4', title: 'ExampleMail', username: 'user@mail.com', password: 'pass4', category: 'Email');
    final exampleSocial = CredentialItem(id: '5', title: 'ExampleSocial', username: 'social_user', password: 'pass5', category: 'Social');

    final allCredentials = [crunchyroll, steam, testBank, exampleMail, exampleSocial];

    bool matchesCategory(CredentialItem item, String filter) {
      final f = filter.trim().toLowerCase();
      if (f == 'all' || f == 'all credentials') return true;

      final cat = CredentialItem.normalizeCategory(item.category).toLowerCase();
      if (f == 'websites' || f == 'website') {
        return cat == 'websites' || cat == 'website';
      }
      if (f == 'applications' || f == 'apps' || f == 'application') {
        return cat == 'applications' || cat == 'application' || cat == 'apps';
      }
      if (f == 'banking' || f == 'bank') {
        return cat == 'banking' || cat == 'bank';
      }
      if (f == 'email' || f == 'mail') {
        return cat == 'email' || cat == 'mail';
      }
      if (f == 'social') {
        return cat == 'social';
      }
      if (f == 'other') {
        return cat == 'other' || (cat != 'websites' && cat != 'applications' && cat != 'banking' && cat != 'email' && cat != 'social');
      }

      return cat == f;
    }

    List<CredentialItem> filterCredentials(String filter) {
      return allCredentials.where((c) => matchesCategory(c, filter)).toList();
    }

    test('Crunchyroll website credential appears ONLY under Websites & All', () {
      final allResult = filterCredentials('All');
      expect(allResult.map((c) => c.title), contains('Crunchyroll'));

      final websitesResult = filterCredentials('Websites');
      expect(websitesResult.length, equals(1));
      expect(websitesResult.first.title, equals('Crunchyroll'));

      final appsResult = filterCredentials('Applications');
      expect(appsResult.map((c) => c.title), isNot(contains('Crunchyroll')));
      expect(appsResult.length, equals(1));
      expect(appsResult.first.title, equals('Steam'));

      final bankingResult = filterCredentials('Banking');
      expect(bankingResult.map((c) => c.title), isNot(contains('Crunchyroll')));
      expect(bankingResult.length, equals(1));
      expect(bankingResult.first.title, equals('TestBank'));

      final emailResult = filterCredentials('Email');
      expect(emailResult.map((c) => c.title), isNot(contains('Crunchyroll')));
      expect(emailResult.length, equals(1));
      expect(emailResult.first.title, equals('ExampleMail'));

      final socialResult = filterCredentials('Social');
      expect(socialResult.map((c) => c.title), isNot(contains('Crunchyroll')));
      expect(socialResult.length, equals(1));
      expect(socialResult.first.title, equals('ExampleSocial'));

      final otherResult = filterCredentials('Other');
      expect(otherResult.map((c) => c.title), isNot(contains('Crunchyroll')));
      expect(otherResult, isEmpty);
    });
  });
}
