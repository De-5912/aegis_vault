class CredentialItem {
  final String id;
  final String title;
  final String username;
  final String password;
  final String website;
  final String category;
  final String notes;
  final DateTime updatedAt;
  final bool isFavorite;

  CredentialItem({
    required this.id,
    required this.title,
    required this.username,
    required this.password,
    this.website = '',
    String category = 'Websites',
    this.notes = '',
    DateTime? updatedAt,
    this.isFavorite = false,
  }) : category = normalizeCategory(category),
       updatedAt = updatedAt ?? DateTime.now();

  static String normalizeCategory(String raw) {
    final clean = raw.trim().toLowerCase();
    if (clean == 'website' || clean == 'websites' || clean == 'web') {
      return 'Websites';
    }
    if (clean == 'application' ||
        clean == 'applications' ||
        clean == 'app' ||
        clean == 'apps') {
      return 'Applications';
    }
    if (clean == 'banking' || clean == 'bank' || clean == 'financial') {
      return 'Banking';
    }
    if (clean == 'email' || clean == 'mail') return 'Email';
    if (clean == 'social' || clean == 'social media') return 'Social';
    if (clean == 'work' ||
        clean == 'personal' ||
        clean == 'other' ||
        clean == 'general') {
      return raw.trim();
    }
    return raw.trim().isEmpty ? 'Websites' : raw.trim();
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'username': username,
    'password': password,
    'website': website,
    'category': category,
    'notes': notes,
    'updatedAt': updatedAt.toIso8601String(),
    'isFavorite': isFavorite,
  };

  factory CredentialItem.fromJson(Map<String, dynamic> json) => CredentialItem(
    id: json['id'] as String,
    title: json['title'] as String? ?? '',
    username: json['username'] as String? ?? '',
    password: json['password'] as String? ?? '',
    website: json['website'] as String? ?? '',
    category: json['category'] as String? ?? 'Websites',
    notes: json['notes'] as String? ?? '',
    updatedAt: json['updatedAt'] != null
        ? DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now()
        : DateTime.now(),
    isFavorite: json['isFavorite'] as bool? ?? false,
  );

  CredentialItem copyWith({
    String? id,
    String? title,
    String? username,
    String? password,
    String? website,
    String? category,
    String? notes,
    DateTime? updatedAt,
    bool? isFavorite,
  }) {
    return CredentialItem(
      id: id ?? this.id,
      title: title ?? this.title,
      username: username ?? this.username,
      password: password ?? this.password,
      website: website ?? this.website,
      category: category ?? this.category,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? DateTime.now(),
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
