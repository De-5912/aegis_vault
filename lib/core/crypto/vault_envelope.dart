import 'dart:convert';

class VaultEnvelope {
  static const maxBytes = 50 * 1024 * 1024;
  final String? localSlot;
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
    this.localSlot,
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
      if (localSlot != null) 'localSlot': localSlot,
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

    final slot = json['localSlot'];
    if (slot != null &&
        (slot is! String || !RegExp(r'^[a-f0-9]{32}$').hasMatch(slot))) {
      throw const FormatException('Invalid device reference');
    }
    return VaultEnvelope(
      localSlot: slot as String?,
      version: json['version'] as int,
      magic: json['magic'] as String,
      kdf: Map<String, dynamic>.from(json['kdf'] as Map),
      wrappedVekMaster: Map<String, dynamic>.from(
        json['wrappedVekMaster'] as Map,
      ),
      wrappedVekRecovery: json['wrappedVekRecovery'] != null
          ? Map<String, dynamic>.from(json['wrappedVekRecovery'] as Map)
          : null,
      encryptedPayload: Map<String, dynamic>.from(
        json['encryptedPayload'] as Map,
      ),
      createdIso:
          json['createdIso'] as String? ?? DateTime.now().toIso8601String(),
      updatedIso:
          json['updatedIso'] as String? ?? DateTime.now().toIso8601String(),
    )..validate();
  }

  VaultEnvelope withSlot(String? slot) => VaultEnvelope(
    localSlot: slot,
    version: version,
    magic: magic,
    kdf: kdf,
    wrappedVekMaster: wrappedVekMaster,
    wrappedVekRecovery: wrappedVekRecovery,
    encryptedPayload: encryptedPayload,
    createdIso: createdIso,
    updatedIso: updatedIso,
  );

  void validate() {
    if (version != currentVersion ||
        magic != currentMagic ||
        kdf['algorithm'] != 'Argon2id' ||
        kdf['memoryKb'] != 65536 ||
        kdf['iterations'] != 3 ||
        kdf['parallelism'] != 1 ||
        DateTime.tryParse(createdIso) == null ||
        DateTime.tryParse(updatedIso) == null) {
      throw const FormatException('Unsupported vault parameters');
    }
    void check(Map<String, dynamic> map, String field, int size) {
      final s = map[field];
      if (s is! String ||
          s.length != ((size + 2) ~/ 3) * 4 ||
          base64Decode(s).length != size) {
        throw const FormatException('Invalid encryption field');
      }
    }

    check(kdf, 'salt', 16);
    if (wrappedVekRecovery != null) check(wrappedVekRecovery!, 'salt', 16);
    for (final box in [
      wrappedVekMaster,
      ?wrappedVekRecovery,
      encryptedPayload,
    ]) {
      check(box, 'nonce', 12);
      check(box, 'mac', 16);
      if (!identical(box, encryptedPayload)) check(box, 'cipherText', 32);
    }
    final payload = encryptedPayload['cipherText'];
    if (payload is! String ||
        payload.isEmpty ||
        payload.length > maxBytes ||
        payload.length % 4 != 0) {
      throw const FormatException('Invalid encrypted document');
    }
  }

  String serialize() => jsonEncode(toJson());

  factory VaultEnvelope.deserialize(String jsonStr) {
    if (jsonStr.length > maxBytes) {
      throw FormatException('Vault payload exceeds maximum safe bounds.');
    }
    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      return VaultEnvelope.fromJson(map);
    } on TypeError {
      throw const FormatException('Malformed vault document');
    }
  }
}
