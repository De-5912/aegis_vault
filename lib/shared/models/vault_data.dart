import 'dart:convert';

import 'credential_item.dart';
import 'card_item.dart';
import 'bank_account_item.dart';
import 'secure_note_item.dart';

class VaultData {
  final List<CredentialItem> credentials;
  final List<CardItem> cards;
  final List<BankAccountItem> bankAccounts;
  final List<SecureNoteItem> notes;

  VaultData({
    List<CredentialItem>? credentials,
    List<CardItem>? cards,
    List<BankAccountItem>? bankAccounts,
    List<SecureNoteItem>? notes,
  }) : credentials = List.unmodifiable(credentials ?? []),
       cards = List.unmodifiable(cards ?? []),
       bankAccounts = List.unmodifiable(bankAccounts ?? []),
       notes = List.unmodifiable(notes ?? []);

  Map<String, dynamic> toJson() => {
    'credentials': credentials.map((e) => e.toJson()).toList(),
    'cards': cards.map((e) => e.toJson()).toList(),
    'bankAccounts': bankAccounts.map((e) => e.toJson()).toList(),
    'notes': notes.map((e) => e.toJson()).toList(),
  };

  factory VaultData.fromJson(Map<String, dynamic> json) => VaultData(
    credentials: (json['credentials'] as List? ?? [])
        .map(
          (e) => CredentialItem.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList(),
    cards: (json['cards'] as List? ?? [])
        .map((e) => CardItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    bankAccounts: (json['bankAccounts'] as List? ?? [])
        .map(
          (e) => BankAccountItem.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList(),
    notes: (json['notes'] as List? ?? [])
        .map(
          (e) => SecureNoteItem.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList(),
  );

  String serialize() => jsonEncode(toJson());

  factory VaultData.deserialize(String jsonStr) {
    final map = jsonDecode(jsonStr) as Map<String, dynamic>;
    for (final name in ['credentials', 'cards', 'bankAccounts', 'notes']) {
      final rows = map[name];
      if (rows is! List) {
        throw const FormatException('Missing vault collection');
      }
      final ids = <String>{};
      for (final row in rows) {
        if (row is! Map ||
            row['id'] is! String ||
            (row['id'] as String).trim().isEmpty ||
            !ids.add(row['id'] as String)) {
          throw const FormatException('Invalid or duplicate record');
        }
      }
    }
    return VaultData.fromJson(map);
  }

  VaultData copyWith({
    List<CredentialItem>? credentials,
    List<CardItem>? cards,
    List<BankAccountItem>? bankAccounts,
    List<SecureNoteItem>? notes,
  }) {
    return VaultData(
      credentials: credentials ?? this.credentials,
      cards: cards ?? this.cards,
      bankAccounts: bankAccounts ?? this.bankAccounts,
      notes: notes ?? this.notes,
    );
  }
}
