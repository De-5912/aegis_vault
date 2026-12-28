import 'dart:convert';
import 'dart:math';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

class CryptoService {
  final AesGcm _aesGcm = AesGcm.with256bits();
  final Random _secureRandom = Random.secure();

  /// Generate cryptographically secure random bytes
  List<int> generateRandomBytes(int length) {
    final bytes = Uint8List(length);
    for (int i = 0; i < length; i++) {
      bytes[i] = _secureRandom.nextInt(256);
    }
    return bytes;
  }

  /// Derive key from passphrase using Argon2id
  Future<List<int>> deriveKeyArgon2id({
    required String passphrase,
    required List<int> salt,
    int memory = 65536,
    int iterations = 3,
    int parallelism = 1,
    int hashLength = 32,
  }) async {
    return Isolate.run(() async {
      final argon2 = Argon2id(
        memory: memory,
        iterations: iterations,
        parallelism: parallelism,
        hashLength: hashLength,
      );

      final secretKey = await argon2.deriveKeyFromPassword(
        password: passphrase,
        nonce: salt,
      );

      return Uint8List.fromList(await secretKey.extractBytes());
    });
  }

  /// Encrypt arbitrary byte data with AES-256-GCM
  Future<Map<String, String>> encryptAesGcm({
    required List<int> data,
    required List<int> keyBytes,
  }) async {
    final nonce = generateRandomBytes(12);
    final secretBox = await _aesGcm.encrypt(
      data,
      secretKey: SecretKey(keyBytes),
      nonce: nonce,
    );

    return {
      'cipherText': base64Encode(secretBox.cipherText),
      'nonce': base64Encode(secretBox.nonce),
      'mac': base64Encode(secretBox.mac.bytes),
    };
  }

  /// Decrypt AES-256-GCM payload
  Future<List<int>> decryptAesGcm({
    required Map<String, dynamic> encryptedPayload,
    required List<int> keyBytes,
  }) async {
    final cipherText = base64Decode(encryptedPayload['cipherText'] as String);
    final nonce = base64Decode(encryptedPayload['nonce'] as String);
    final macBytes = base64Decode(encryptedPayload['mac'] as String);

    final secretBox = SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes));

    return await _aesGcm.decrypt(secretBox, secretKey: SecretKey(keyBytes));
  }

  /// Encrypt string payload (e.g. Vault JSON data)
  Future<Map<String, String>> encryptString({
    required String text,
    required List<int> keyBytes,
  }) async {
    final data = utf8.encode(text);
    return await encryptAesGcm(data: data, keyBytes: keyBytes);
  }

  /// Decrypt string payload
  Future<String> decryptString({
    required Map<String, dynamic> encryptedPayload,
    required List<int> keyBytes,
  }) async {
    final decryptedBytes = await decryptAesGcm(
      encryptedPayload: encryptedPayload,
      keyBytes: keyBytes,
    );
    return utf8.decode(decryptedBytes);
  }

  /// Key wrapping: Encrypt a 32-byte VEK with a derived key
  Future<Map<String, String>> wrapKey({
    required List<int> vek,
    required List<int> wrappingKey,
  }) async {
    return await encryptAesGcm(data: vek, keyBytes: wrappingKey);
  }

  /// Key unwrapping: Decrypt wrapped VEK
  Future<List<int>> unwrapKey({
    required Map<String, dynamic> wrappedPayload,
    required List<int> wrappingKey,
  }) async {
    return await decryptAesGcm(
      encryptedPayload: wrappedPayload,
      keyBytes: wrappingKey,
    );
  }

  /// Generate a 64-character hex Emergency Recovery Key
  String generateEmergencyRecoveryKey() {
    final bytes = generateRandomBytes(32);
    final hexChars = bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    final blocks = <String>[];
    for (int i = 0; i < 64; i += 8) {
      blocks.add(hexChars.substring(i, i + 8).toUpperCase());
    }
    return blocks.join('-');
  }
}
