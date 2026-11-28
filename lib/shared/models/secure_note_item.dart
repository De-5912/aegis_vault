class SecureNoteItem {
  final String id;
  final String title;
  final String content;
  final String category;
  final bool requiresExtraAuth;
  final DateTime updatedAt;
  final bool isFavorite;

  SecureNoteItem({
    required this.id,
    required this.title,
    required this.content,
    this.category = 'General',
    this.requiresExtraAuth = false,
    DateTime? updatedAt,
    this.isFavorite = false,
  }) : updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'category': category,
        'requiresExtraAuth': requiresExtraAuth,
        'updatedAt': updatedAt.toIso8601String(),
        'isFavorite': isFavorite,
      };

  factory SecureNoteItem.fromJson(Map<String, dynamic> json) => SecureNoteItem(
        id: json['id'] as String,
        title: json['title'] as String? ?? '',
        content: json['content'] as String? ?? '',
        category: json['category'] as String? ?? 'General',
        requiresExtraAuth: json['requiresExtraAuth'] as bool? ?? false,
        updatedAt: json['updatedAt'] != null
            ? DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now()
            : DateTime.now(),
        isFavorite: json['isFavorite'] as bool? ?? false,
      );

  SecureNoteItem copyWith({
    String? id,
    String? title,
    String? content,
    String? category,
    bool? requiresExtraAuth,
    DateTime? updatedAt,
    bool? isFavorite,
  }) {
    return SecureNoteItem(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      category: category ?? this.category,
      requiresExtraAuth: requiresExtraAuth ?? this.requiresExtraAuth,
      updatedAt: updatedAt ?? DateTime.now(),
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
