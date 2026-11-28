import 'dart:convert';

class VaultEnvelope {
  final int version;
  final String magic;
  final Map<String, dynamic> kdf;
  final Map<String, dynamic> wrappedVekMaster;
  final Map<String, dynamic>? wrappedVekRecovery;
  final Map<String, dynamic> encryptedPayload;
  final String createdIso;
  final String updatedIso;

  static const String currentMagic = 'AEGIS_VAULT_V1';
  static const int currentVersion = 1;

  VaultEnvelope({
    required this.version,
    required this.magic,
    required this.kdf,
    required this.wrappedVekMaster,
    this.wrappedVekRecovery,
    required this.encryptedPayload,
    required this.createdIso,
    required this.updatedIso,
  });

  Map<String, dynamic> toJson() {
    return {
      'version': version,
      'magic': magic,
      'kdf': kdf,
      'wrappedVekMaster': wrappedVekMaster,
      if (wrappedVekRecovery != null) 'wrappedVekRecovery': wrappedVekRecovery,
      'encryptedPayload': encryptedPayload,
      'createdIso': createdIso,
      'updatedIso': updatedIso,
    };
  }

  factory VaultEnvelope.fromJson(Map<String, dynamic> json) {
    if (json['magic'] != currentMagic) {
      throw FormatException('Invalid or unsupported Aegis Vault magic header.');
    }
    
    if (json['version'] != currentVersion) {
      throw FormatException('Unsupported Aegis Vault format version.');
    }

    return VaultEnvelope(
      version: json['version'] as int,
      magic: json['magic'] as String,
      kdf: Map<String, dynamic>.from(json['kdf'] as Map),
      wrappedVekMaster: Map<String, dynamic>.from(json['wrappedVekMaster'] as Map),
      wrappedVekRecovery: json['wrappedVekRecovery'] != null
          ? Map<String, dynamic>.from(json['wrappedVekRecovery'] as Map)
          : null,
      encryptedPayload: Map<String, dynamic>.from(json['encryptedPayload'] as Map),
      createdIso: json['createdIso'] as String? ?? DateTime.now().toIso8601String(),
      updatedIso: json['updatedIso'] as String? ?? DateTime.now().toIso8601String(),
    );
  }

  String serialize() => jsonEncode(toJson());

  factory VaultEnvelope.deserialize(String jsonStr) {
    if (jsonStr.length > 50 * 1024 * 1024) { // Arbitrary 50MB protection
      throw FormatException('Vault payload exceeds maximum safe bounds.');
    }
    final map = jsonDecode(jsonStr) as Map<String, dynamic>;
    return VaultEnvelope.fromJson(map);
  }
}
