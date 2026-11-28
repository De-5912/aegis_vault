class BankAccountItem {
  final String id;
  final String bankName;
  final String accountHolderName;
  final String accountNumber; // Concealed by default in UI
  final String ifsc;
  final String branch;
  final String accountType; // Savings, Current, Salary, Fixed Deposit, Other
  final String customerId; // Alphanumeric Customer ID
  final String netBankingUserId; // NetBanking User ID
  final String netBankingPassword; // NetBanking password (encrypted at rest)
  final String? linkedCredentialId; // Optional link to CredentialItem
  final String notes;
  final DateTime updatedAt;
  final bool isFavorite;

  BankAccountItem({
    required this.id,
    required this.bankName,
    required this.accountHolderName,
    required this.accountNumber,
    this.ifsc = '',
    this.branch = '',
    String accountType = 'Savings',
    this.customerId = '',
    this.netBankingUserId = '',
    this.netBankingPassword = '',
    this.linkedCredentialId,
    this.notes = '',
    DateTime? updatedAt,
    this.isFavorite = false,
  })  : accountType = _normalizeAccountType(accountType),
        updatedAt = updatedAt ?? DateTime.now();

  static String _normalizeAccountType(String raw) {
    final clean = raw.trim().toLowerCase();
    if (clean == 'checking' || clean == 'current') return 'Current';
    if (clean == 'savings') return 'Savings';
    if (clean == 'salary') return 'Salary';
    if (clean == 'fixed deposit' || clean == 'fd') return 'Fixed Deposit';
    return raw.trim().isEmpty ? 'Savings' : raw.trim();
  }

  String get maskedAccountNumber {
    final clean = accountNumber.replaceAll(RegExp(r'\s+'), '');
    if (clean.length < 4) return '••••••••••••';
    final last4 = clean.substring(clean.length - 4);
    return '••••••••$last4';
  }

  String get maskedNetBankingPassword {
    if (netBankingPassword.isEmpty) return '';
    return '••••••••';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bankName': bankName,
        'accountHolderName': accountHolderName,
        'accountNumber': accountNumber,
        'ifsc': ifsc,
        'branch': branch,
        'accountType': accountType,
        'customerId': customerId,
        'netBankingUserId': netBankingUserId,
        'netBankingPassword': netBankingPassword,
        if (linkedCredentialId != null) 'linkedCredentialId': linkedCredentialId,
        'notes': notes,
        'updatedAt': updatedAt.toIso8601String(),
        'isFavorite': isFavorite,
      };

  factory BankAccountItem.fromJson(Map<String, dynamic> json) => BankAccountItem(
        id: json['id'] as String,
        bankName: json['bankName'] as String? ?? '',
        accountHolderName: json['accountHolderName'] as String? ?? '',
        accountNumber: json['accountNumber'] as String? ?? '',
        ifsc: json['ifsc'] as String? ?? '',
        branch: json['branch'] as String? ?? '',
        accountType: json['accountType'] as String? ?? 'Savings',
        customerId: json['customerId'] as String? ?? '',
        netBankingUserId: json['netBankingUserId'] as String? ?? '',
        netBankingPassword: json['netBankingPassword'] as String? ?? '',
        linkedCredentialId: json['linkedCredentialId'] as String?,
        notes: json['notes'] as String? ?? '',
        updatedAt: json['updatedAt'] != null
            ? DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now()
            : DateTime.now(),
        isFavorite: json['isFavorite'] as bool? ?? false,
      );

  BankAccountItem copyWith({
    String? id,
    String? bankName,
    String? accountHolderName,
    String? accountNumber,
    String? ifsc,
    String? branch,
    String? accountType,
    String? customerId,
    String? netBankingUserId,
    String? netBankingPassword,
    String? linkedCredentialId,
    String? notes,
    DateTime? updatedAt,
    bool? isFavorite,
  }) {
    return BankAccountItem(
      id: id ?? this.id,
      bankName: bankName ?? this.bankName,
      accountHolderName: accountHolderName ?? this.accountHolderName,
      accountNumber: accountNumber ?? this.accountNumber,
      ifsc: ifsc ?? this.ifsc,
      branch: branch ?? this.branch,
      accountType: accountType ?? this.accountType,
      customerId: customerId ?? this.customerId,
      netBankingUserId: netBankingUserId ?? this.netBankingUserId,
      netBankingPassword: netBankingPassword ?? this.netBankingPassword,
      linkedCredentialId: linkedCredentialId ?? this.linkedCredentialId,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? DateTime.now(),
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
