class CardItem {
  final String id;
  final String bankName;
  final String cardNickname;
  final String cardholderName;
  final String cardNumber; // Concealed by default in UI
  final String expirationMonth;
  final String expirationYear;
  final String cardNetwork; // Visa, Mastercard, Amex, RuPay, Other
  final String cardCategory; // Credit, Debit, Prepaid
  final String notes;
  final DateTime updatedAt;
  final bool isFavorite;

  CardItem({
    required this.id,
    required this.bankName,
    required this.cardNickname,
    required this.cardholderName,
    required this.cardNumber,
    required this.expirationMonth,
    required this.expirationYear,
    String cardNetwork = 'Visa',
    String cardCategory = 'Credit',
    this.notes = '',
    DateTime? updatedAt,
    this.isFavorite = false,
  })  : cardNetwork = _normalizeNetwork(cardNetwork),
        cardCategory = _normalizeCategory(cardCategory),
        updatedAt = updatedAt ?? DateTime.now();

  static String _normalizeNetwork(String raw) {
    final clean = raw.trim().toLowerCase();
    if (clean.contains('visa')) return 'Visa';
    if (clean.contains('master')) return 'Mastercard';
    if (clean.contains('amex') || clean.contains('american')) return 'Amex';
    if (clean.contains('rupay')) return 'RuPay';
    return raw.trim().isEmpty ? 'Visa' : raw.trim();
  }

  static String _normalizeCategory(String raw) {
    final clean = raw.trim().toLowerCase();
    if (clean.contains('debit')) return 'Debit';
    if (clean.contains('credit')) return 'Credit';
    if (clean.contains('prepaid')) return 'Prepaid';
    return raw.trim().isEmpty ? 'Credit' : raw.trim();
  }

  String get maskedCardNumber {
    final clean = cardNumber.replaceAll(RegExp(r'\s+'), '');
    if (clean.length < 4) return '•••• •••• •••• ••••';
    final last4 = clean.substring(clean.length - 4);
    return '•••• •••• •••• $last4';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bankName': bankName,
        'cardNickname': cardNickname,
        'cardholderName': cardholderName,
        'cardNumber': cardNumber,
        'expirationMonth': expirationMonth,
        'expirationYear': expirationYear,
        'cardNetwork': cardNetwork,
        'cardCategory': cardCategory,
        'notes': notes,
        'updatedAt': updatedAt.toIso8601String(),
        'isFavorite': isFavorite,
      };

  factory CardItem.fromJson(Map<String, dynamic> json) => CardItem(
        id: json['id'] as String,
        bankName: json['bankName'] as String? ?? '',
        cardNickname: json['cardNickname'] as String? ?? '',
        cardholderName: json['cardholderName'] as String? ?? '',
        cardNumber: json['cardNumber'] as String? ?? '',
        expirationMonth: json['expirationMonth'] as String? ?? '',
        expirationYear: json['expirationYear'] as String? ?? '',
        cardNetwork: json['cardNetwork'] as String? ?? 'Visa',
        cardCategory: json['cardCategory'] as String? ?? 'Credit',
        notes: json['notes'] as String? ?? '',
        updatedAt: json['updatedAt'] != null
            ? DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now()
            : DateTime.now(),
        isFavorite: json['isFavorite'] as bool? ?? false,
      );

  CardItem copyWith({
    String? id,
    String? bankName,
    String? cardNickname,
    String? cardholderName,
    String? cardNumber,
    String? expirationMonth,
    String? expirationYear,
    String? cardNetwork,
    String? cardCategory,
    String? notes,
    DateTime? updatedAt,
    bool? isFavorite,
  }) {
    return CardItem(
      id: id ?? this.id,
      bankName: bankName ?? this.bankName,
      cardNickname: cardNickname ?? this.cardNickname,
      cardholderName: cardholderName ?? this.cardholderName,
      cardNumber: cardNumber ?? this.cardNumber,
      expirationMonth: expirationMonth ?? this.expirationMonth,
      expirationYear: expirationYear ?? this.expirationYear,
      cardNetwork: cardNetwork ?? this.cardNetwork,
      cardCategory: cardCategory ?? this.cardCategory,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? DateTime.now(),
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
