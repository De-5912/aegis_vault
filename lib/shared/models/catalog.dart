import 'credential_item.dart';
import 'bank_account_item.dart';
import 'card_item.dart';
import 'secure_note_item.dart';
import 'vault_data.dart';

enum Kind {
  login('Password', 'Passwords'),
  bank('Bank account', 'Banks'),
  card('Payment card', 'Cards'),
  note('Secure note', 'Notes');

  const Kind(this.label, this.plural);
  final String label, plural;
}

class Record {
  Record(
    this.kind,
    this.item,
    this.title,
    this.category,
    this.subtitle,
    String haystack,
    this.id,
    this.favorite,
    this.updated,
  ) : search = '$title $category $haystack'.toLowerCase();
  final Kind kind;
  final Object item;
  final String title, category, subtitle, search, id;
  final bool favorite;
  final DateTime updated;
  bool get protected =>
      item is SecureNoteItem && (item as SecureNoteItem).requiresExtraAuth;
  String get key => '${kind.name}/$id';
  Map<String, dynamic> get fields => switch (item) {
    CredentialItem c => c.toJson(),
    BankAccountItem b => b.toJson(),
    CardItem c => c.toJson(),
    SecureNoteItem n => n.toJson(),
    _ => throw StateError('Unknown record'),
  };
}

class Catalog {
  Catalog(VaultData vault)
    : records = [
        for (final c in vault.credentials)
          Record(
            Kind.login,
            c,
            c.title,
            c.category,
            c.category,
            '${c.username} ${c.website}',
            c.id,
            c.isFavorite,
            c.updatedAt,
          ),
        for (final b in vault.bankAccounts)
          Record(
            Kind.bank,
            b,
            b.bankName,
            b.accountType,
            '${b.accountType} · ${b.maskedAccountNumber}',
            '${b.branch} ${b.accountHolderName} ${b.maskedAccountNumber}',
            b.id,
            b.isFavorite,
            b.updatedAt,
          ),
        for (final c in vault.cards)
          Record(
            Kind.card,
            c,
            c.cardNickname,
            c.cardCategory,
            '${c.cardNetwork} · ${c.maskedCardNumber.split(" ").last}',
            '${c.bankName} ${c.cardNetwork} ${c.maskedCardNumber}',
            c.id,
            c.isFavorite,
            c.updatedAt,
          ),
        for (final n in vault.notes)
          Record(
            Kind.note,
            n,
            n.title,
            n.category,
            n.category,
            n.requiresExtraAuth ? '' : n.content,
            n.id,
            n.isFavorite,
            n.updatedAt,
          ),
      ] {
    records.sort((a, b) => b.updated.compareTo(a.updated));
    for (final r in records) {
      byKey[r.key] = r;
      categories[r.kind]!.add(r.category);
      if (r.item is CardItem) {
        categories[r.kind]!.add((r.item as CardItem).cardNetwork);
      }
    }
    final counts = <String, int>{};
    for (final c in vault.credentials) {
      counts.update(c.password, (n) => n + 1, ifAbsent: () => 1);
    }
    for (final c in vault.credentials) {
      if (counts[c.password]! > 1) reused.add(c.id);
    }
  }
  final categories = {for (final k in Kind.values) k: <String>{}};
  final List<Record> records;
  final byKey = <String, Record>{};
  final reused = <String>{};
  List<Record> filter({
    String query = '',
    Kind? kind,
    bool favorites = false,
    bool alphabetical = false,
    String? category,
    bool duplicates = false,
  }) {
    final q = query.trim().toLowerCase();
    final matches = records.where((r) {
      if (kind != null && r.kind != kind ||
          favorites && !r.favorite ||
          duplicates && (r.kind != Kind.login || !reused.contains(r.id))) {
        return false;
      }
      if (category != null &&
          r.category != category &&
          !(r.item is CardItem &&
              (r.item as CardItem).cardNetwork == category)) {
        return false;
      }
      return q.isEmpty || r.search.contains(q);
    }).toList();
    if (alphabetical) {
      matches.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
    }
    return matches;
  }
}

VaultData applyRecord(
  VaultData data,
  Kind kind,
  Map<String, dynamic> fields, {
  bool remove = false,
}) {
  List<T> update<T>(
    List<T> rows,
    String Function(T) id,
    T Function(Map<String, dynamic>) parse,
  ) {
    final next = [...rows];
    final index = next.indexWhere((e) => id(e) == fields['id']);
    if (remove) {
      if (index >= 0) next.removeAt(index);
    } else if (index < 0) {
      next.add(parse(fields));
    } else {
      next[index] = parse(fields);
    }
    return next;
  }

  return switch (kind) {
    Kind.login => data.copyWith(
      credentials: update(
        data.credentials,
        (c) => c.id,
        CredentialItem.fromJson,
      ),
      bankAccounts: remove
          ? [
              for (final b in data.bankAccounts)
                if (b.linkedCredentialId == fields['id'])
                  BankAccountItem.fromJson(
                    b.toJson()..remove('linkedCredentialId'),
                  )
                else
                  b,
            ]
          : null,
    ),
    Kind.bank => data.copyWith(
      bankAccounts: update(
        data.bankAccounts,
        (b) => b.id,
        BankAccountItem.fromJson,
      ),
    ),
    Kind.card => data.copyWith(
      cards: update(data.cards, (c) => c.id, CardItem.fromJson),
    ),
    Kind.note => data.copyWith(
      notes: update(data.notes, (n) => n.id, SecureNoteItem.fromJson),
    ),
  };
}

bool validCard(String raw) {
  final digits = raw.replaceAll(RegExp(r'[ -]'), '');
  if (!RegExp(r'^\d{12,19}$').hasMatch(digits) ||
      digits.split('').toSet().length == 1) {
    return false;
  }
  var sum = 0;
  for (var i = 0; i < digits.length; i++) {
    var v = int.parse(digits[digits.length - i - 1]);
    if (i.isOdd) {
      v *= 2;
      if (v > 9) v -= 9;
    }
    sum += v;
  }
  return sum % 10 == 0;
}
