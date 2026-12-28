import 'package:aegis_vault/core/crypto/password_generator.dart';
import 'package:aegis_vault/shared/models/catalog.dart';
import 'package:aegis_vault/shared/models/vault_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sample = VaultData.fromJson({
    'credentials': [
      {
        'id': 'a',
        'title': 'Mailbox',
        'username': 'ava',
        'website': 'site.example',
        'category': 'Web',
        'password': 'hidden',
      },
      {
        'id': 'b',
        'title': 'Calendar',
        'category': 'apps',
        'isFavorite': true,
        'password': 'hidden',
      },
      {'id': 'c', 'title': 'Shop', 'category': 'Email', 'password': 'other'},
    ],
    'bankAccounts': [
      {
        'id': 'd',
        'bankName': 'Savings Co',
        'accountType': 'Checking',
        'linkedCredentialId': 'a',
        'customerId': 'privateID',
        'accountNumber': '0011223344',
      },
    ],
    'cards': [
      {
        'id': 'e',
        'cardNickname': 'Travel',
        'cardCategory': 'debit',
        'cardNetwork': 'RuPay',
      },
    ],
    'notes': [
      {
        'id': 'f',
        'title': 'Note',
        'category': 'Work',
        'content': 'invisible',
        'requiresExtraAuth': true,
      },
      {
        'id': 'g',
        'title': 'Misc',
        'category': 'General',
        'content': 'ordinary note',
      },
    ],
  });
  final index = Catalog(sample);
  test('production filters match exact categories, networks and favorites', () {
    for (final (category, id) in [
      ('Websites', 'a'),
      ('Applications', 'b'),
      ('Email', 'c'),
      ('Current', 'd'),
      ('Debit', 'e'),
      ('RuPay', 'e'),
      ('Work', 'f'),
    ]) {
      expect(index.filter(category: category).single.id, id);
    }
    expect(index.filter(favorites: true).single.id, 'b');
    expect(
      index.filter(duplicates: true).map((r) => r.id),
      unorderedEquals(['a', 'b']),
    );
    expect(index.filter(kind: Kind.login, alphabetical: true).first.id, 'b');
  });
  test('search includes aliases and ordinary notes but skips protected content and passwords', () {
    for (final q in ['hidden', 'invisible', 'privateID', '00112233']) {
      expect(index.filter(query: q), isEmpty);
    }
    for (final q in [' AVA ', 'Site.Example', 'ordinary', '3344']) {
      expect(index.filter(query: q), hasLength(1));
    }
  });
  test('edits keep metadata and deletion detaches a bank relationship', () {
    final r = index.byKey['note/f']!;
    final edited = applyRecord(sample, r.kind, r.fields..['title'] = 'Revised');
    expect(edited.notes.first.requiresExtraAuth, true);
    expect(sample.notes.first.title, 'Note');
    final deleted = applyRecord(edited, Kind.login, {'id': 'a'}, remove: true);
    expect(deleted.bankAccounts.first.linkedCredentialId, isNull);
    expect(deleted.credentials, hasLength(2));
    expect(() => deleted.notes.clear(), throwsUnsupportedError);
  });
  test('reject incomplete collections, duplicate IDs and invalid cards', () {
    expect(() => VaultData.deserialize('{}'), throwsFormatException);
    final duplicate = sample.toJson();
    (duplicate['notes'] as List).add(sample.notes.first.toJson());
    expect(
      () => VaultData.deserialize(VaultData.fromJson(duplicate).serialize()),
      throwsFormatException,
    );
    expect(validCard('4111 1111 1111 1111'), true);
    for (final n in [
      '4111111111111112',
      '111',
      '0000000000000000',
      '4111x111111111111',
    ]) {
      expect(validCard(n), false);
    }
  });
  test(
    'generator enforces enabled pools and excludes ambiguous characters',
    () {
      for (var i = 0; i < 20; i++) {
        final p = PasswordGenerator.generatePassword(
          const PasswordGeneratorOptions(excludeAmbiguous: true),
        );
        expect(p, hasLength(16));
        expect(RegExp('[l1Io0O]').hasMatch(p), false);
        for (final r in ['[a-z]', '[A-Z]', '[0-9]', '[^a-zA-Z0-9]']) {
          expect(RegExp(r).hasMatch(p), true);
        }
      }
      expect(
        () => PasswordGenerator.generatePassword(
          const PasswordGeneratorOptions(
            includeUppercase: false,
            includeLowercase: false,
            includeDigits: false,
            includeSymbols: false,
          ),
        ),
        throwsArgumentError,
      );
      expect(PasswordGenerator.generatePassphrase().split('-'), hasLength(14));
    },
  );
}
