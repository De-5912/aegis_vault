import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import '../crypto/crypto_service.dart';
import '../crypto/vault_envelope.dart';
import '../storage/secure_storage_service.dart';
import '../storage/local_storage_service.dart';
import '../storage/backup_service.dart';
import '../../shared/models/vault_data.dart';

enum AuthStage { deviceAuth, aegisPin, unlocked }

class AuthService extends ChangeNotifier {
  final CryptoService _crypto = CryptoService();
  final SecureStorageService _secureStorage = SecureStorageService();
  final LocalStorageService _localStorage = LocalStorageService();
  final BackupService _backupService = BackupService();
  final LocalAuthentication _localAuth = LocalAuthentication();

  bool _isInitialized = false;
  bool _isVaultCreated = false;
  bool _isUnlocked = false;

  List<int>? _vek;
  VaultData? _vaultData;
  VaultEnvelope? _currentEnvelope;

  // 2-Stage MFA State
  bool _stage1DeviceAuthPassed = false;
  String? _stage1BiometricSecret;

  int _failedPinAttempts = 0;
  DateTime? _lockoutUntil;
  bool _biometricAvailable = false;
  bool _biometricEnabled = false;
  int _lockTimeoutMinutes = 5;

  bool get isInitialized => _isInitialized;
  bool get isVaultCreated => _isVaultCreated;
  bool get isUnlocked => _isUnlocked;
  bool get stage1DeviceAuthPassed => _stage1DeviceAuthPassed;
  VaultData? get vaultData => _vaultData;
  VaultEnvelope? get currentEnvelope => _currentEnvelope;
  int get failedPinAttempts => _failedPinAttempts;
  bool get isLockedOut => _lockoutUntil != null && DateTime.now().isBefore(_lockoutUntil!);
  int get lockoutSecondsRemaining => isLockedOut
      ? _lockoutUntil!.difference(DateTime.now()).inSeconds
      : 0;
  bool get biometricAvailable => _biometricAvailable;
  bool get biometricEnabled => _biometricEnabled;
  int get lockTimeoutMinutes => _lockTimeoutMinutes;

  Future<void> init() async {
    _isVaultCreated = await _localStorage.hasVaultFile();
    _biometricAvailable = await _localAuth.canCheckBiometrics || await _localAuth.isDeviceSupported();
    _biometricEnabled = await _secureStorage.isBiometricsEnabled();
    _lockTimeoutMinutes = await _secureStorage.getLockTimeoutMinutes();
    _isInitialized = true;
    notifyListeners();
  }

  /// Create a brand new vault
  Future<String> createVault({
    required String masterPassphrase,
    required String pin,
    required bool enableBiometrics,
  }) async {
    // 1. Generate 32-byte Vault Encryption Key (VEK)
    final vek = _crypto.generateRandomBytes(32);

    // 2. Derive Master Key using Argon2id
    final masterSalt = _crypto.generateRandomBytes(16);
    final masterKey = await _crypto.deriveKeyArgon2id(
      passphrase: masterPassphrase,
      salt: masterSalt,
    );

    // 3. Wrap VEK with Master Key
    final wrappedVekMaster = await _crypto.wrapKey(
      vek: vek,
      wrappingKey: masterKey,
    );

    // Generate Common PIN Salt/Hash for verification
    final pinSalt = _crypto.generateRandomBytes(16);
    final pinHashBytes = await _crypto.deriveKeyArgon2id(
      passphrase: pin,
      salt: pinSalt,
      iterations: 1,
    );
    await _secureStorage.savePinData(
      pinHash: base64Encode(pinHashBytes),
      pinSalt: base64Encode(pinSalt),
    );

    // Security Migration Phase 2: Do NOT store PIN-only bypass if biometrics enabled
    if (enableBiometrics) {
      final biometricSecretBytes = _crypto.generateRandomBytes(32);
      final biometricSecretStr = base64Encode(biometricSecretBytes);
      final mfaSalt = _crypto.generateRandomBytes(16);
      final mfaKey = await _crypto.deriveKeyArgon2id(
        passphrase: '$biometricSecretStr:$pin',
        salt: mfaSalt,
      );
      final wrappedVekBiometric = await _crypto.wrapKey(
        vek: vek,
        wrappingKey: mfaKey,
      );
      wrappedVekBiometric['salt'] = base64Encode(mfaSalt);

      await _secureStorage.saveBiometricLocalSecret(biometricSecretStr);
      await _secureStorage.saveWrappedVekBiometric(jsonEncode(wrappedVekBiometric));
      await _secureStorage.deleteWrappedVekLocal();
    } else {
      final pinKey = await _crypto.deriveKeyArgon2id(
        passphrase: pin,
        salt: pinSalt,
      );
      final wrappedVekLocal = await _crypto.wrapKey(
        vek: vek,
        wrappingKey: pinKey,
      );
      await _secureStorage.saveWrappedVekLocal(jsonEncode(wrappedVekLocal));
      await _secureStorage.deleteWrappedVekBiometric();
      await _secureStorage.deleteBiometricLocalSecret();
    }

    // 7. Generate Emergency Recovery Key
    final recoveryKey = _crypto.generateEmergencyRecoveryKey();
    final recoverySalt = _crypto.generateRandomBytes(16);
    final recoveryKeyBytes = await _crypto.deriveKeyArgon2id(
      passphrase: recoveryKey,
      salt: recoverySalt,
    );

    final wrappedVekRecovery = await _crypto.wrapKey(
      vek: vek,
      wrappingKey: recoveryKeyBytes,
    );
    wrappedVekRecovery['salt'] = base64Encode(recoverySalt);

    await _secureStorage.setBiometricsEnabled(enableBiometrics);
    _biometricEnabled = enableBiometrics;

    // 9. Create empty initial VaultData and encrypt
    final initialVault = VaultData();
    final encryptedPayload = await _crypto.encryptString(
      text: initialVault.serialize(),
      keyBytes: vek,
    );

    // 10. Build envelope and save to local storage
    final nowIso = DateTime.now().toIso8601String();
    final envelope = VaultEnvelope(
      version: VaultEnvelope.currentVersion,
      magic: VaultEnvelope.currentMagic,
      kdf: {
        'algorithm': 'Argon2id',
        'salt': base64Encode(masterSalt),
        'memoryKb': 65536,
        'iterations': 3,
        'parallelism': 1,
      },
      wrappedVekMaster: wrappedVekMaster,
      wrappedVekRecovery: wrappedVekRecovery,
      encryptedPayload: encryptedPayload,
      createdIso: nowIso,
      updatedIso: nowIso,
    );

    await _localStorage.saveEnvelope(envelope);

    _vek = vek;
    _vaultData = initialVault;
    _currentEnvelope = envelope;
    _isVaultCreated = true;
    _isUnlocked = true;
    _failedPinAttempts = 0;
    _stage1DeviceAuthPassed = true;
    notifyListeners();

    return recoveryKey;
  }

  /// STAGE 1 — Device Authentication (OS Biometrics / Windows Hello)
  Future<bool> executeStage1DeviceAuth() async {
    if (!_biometricAvailable || !_biometricEnabled) {
      // Biometrics not configured or supported -> Stage 1 skipped for PIN fallback
      _stage1DeviceAuthPassed = true;
      notifyListeners();
      return true;
    }

    final authenticated = await _localAuth.authenticate(
      localizedReason: 'Stage 1 of 2: Trusted Device Authentication',
    );

    if (!authenticated) {
      _stage1DeviceAuthPassed = false;
      _stage1BiometricSecret = null;
      notifyListeners();
      throw Exception('Stage 1 Device Authentication failed or cancelled.');
    }

    _stage1BiometricSecret = await _secureStorage.getBiometricLocalSecret();
    _stage1DeviceAuthPassed = true;
    notifyListeners();
    return true;
  }

  /// STAGE 2 — Independent Aegis PIN Authentication (2-Stage MFA Unlock)
  Future<bool> unlockWithPin(String pin) async {
    if (isLockedOut) {
      throw Exception('Locked out due to repeated failed attempts. Please wait $lockoutSecondsRemaining seconds.');
    }

    // Require Stage 1 completion if biometrics is enabled
    if (_biometricEnabled && !_stage1DeviceAuthPassed) {
      throw Exception('Please complete Stage 1 Device Authentication first.');
    }

    final pinSaltStr = await _secureStorage.getPinSalt();
    if (pinSaltStr == null) {
      throw Exception('Local PIN authentication not configured. Use Master Passphrase.');
    }
    
    final pinSalt = base64Decode(pinSaltStr);
    List<int>? vek;

    try {
      if (_biometricEnabled) {
        // STRICT BIOMETRIC ENFORCEMENT:
        // Attackers who bypass UI cannot unwrap the VEK without the biometric secret.
        // We reject falling back to PIN-only unwrapping if biometrics are mandated.
        final wrappedVekBiometricStr = await _secureStorage.getWrappedVekBiometric();
        if (_stage1BiometricSecret == null || wrappedVekBiometricStr == null) {
           throw Exception('Biometric key material missing or stage 1 bypassed.');
        }

        final wrappedVekBiometric = jsonDecode(wrappedVekBiometricStr) as Map<String, dynamic>;
        final mfaSaltStr = wrappedVekBiometric['salt'] as String?;
        if (mfaSaltStr == null) throw Exception('MFA Salt missing');
        
        final mfaSalt = base64Decode(mfaSaltStr);
        final mfaKey = await _crypto.deriveKeyArgon2id(
          passphrase: '$_stage1BiometricSecret:$pin',
          salt: mfaSalt,
        );
        vek = await _crypto.unwrapKey(
          wrappedPayload: wrappedVekBiometric,
          wrappingKey: mfaKey,
        );
        
        // Security Migration: Delete legacy PIN-only bypass if it still exists
        final legacyPinWrap = await _secureStorage.getWrappedVekLocal();
        if (legacyPinWrap != null) {
            await _secureStorage.deleteWrappedVekLocal();
        }
      } else {
        // Biometrics disabled by user, fallback to PIN-only unwrapping
        final wrappedVekLocalStr = await _secureStorage.getWrappedVekLocal();
        if (wrappedVekLocalStr == null) throw Exception('Local PIN key material missing.');
        
        final wrappedVekLocal = jsonDecode(wrappedVekLocalStr) as Map<String, dynamic>;
        final pinKey = await _crypto.deriveKeyArgon2id(
          passphrase: pin,
          salt: pinSalt,
        );

        vek = await _crypto.unwrapKey(
          wrappedPayload: wrappedVekLocal,
          wrappingKey: pinKey,
        );
      }

      // Load envelope & decrypt payload
      final envelope = await _localStorage.loadEnvelope();
      if (envelope == null) throw Exception('Vault file not found.');

      final payloadStr = await _crypto.decryptString(
        encryptedPayload: envelope.encryptedPayload,
        keyBytes: vek,
      );

      _vek = vek;
      _vaultData = VaultData.deserialize(payloadStr);
      _currentEnvelope = envelope;
      _isUnlocked = true;
      _failedPinAttempts = 0;
      notifyListeners();
      return true;
    } catch (e) {
      _failedPinAttempts++;
      if (_failedPinAttempts >= 5) {
        _lockoutUntil = DateTime.now().add(const Duration(seconds: 30));
      }
      notifyListeners();
      throw Exception('Incorrect PIN or compromised credentials. Attempt $_failedPinAttempts.');
    }
  }

  /// Unlock vault using Master Passphrase
  Future<bool> unlockWithMasterPassphrase(String passphrase) async {
    final envelope = await _localStorage.loadEnvelope();
    if (envelope == null) throw Exception('Vault file not found.');

    final masterSalt = base64Decode(envelope.kdf['salt'] as String);
    final memoryKb = envelope.kdf['memoryKb'] as int? ?? 65536;
    final iterations = envelope.kdf['iterations'] as int? ?? 3;
    final parallelism = envelope.kdf['parallelism'] as int? ?? 1;

    try {
      final masterKey = await _crypto.deriveKeyArgon2id(
        passphrase: passphrase,
        salt: masterSalt,
        memory: memoryKb,
        iterations: iterations,
        parallelism: parallelism,
      );

      final vek = await _crypto.unwrapKey(
        wrappedPayload: envelope.wrappedVekMaster,
        wrappingKey: masterKey,
      );

      final payloadStr = await _crypto.decryptString(
        encryptedPayload: envelope.encryptedPayload,
        keyBytes: vek,
      );

      _vek = vek;
      _vaultData = VaultData.deserialize(payloadStr);
      _currentEnvelope = envelope;
      _isUnlocked = true;
      _failedPinAttempts = 0;
      _stage1DeviceAuthPassed = true;
      
      // Perform security migration on master passphrase unlock if biometrics enabled
      if (_biometricEnabled) {
          final legacyPinWrap = await _secureStorage.getWrappedVekLocal();
          if (legacyPinWrap != null) {
              await _secureStorage.deleteWrappedVekLocal();
          }
      }
      
      notifyListeners();
      return true;
    } catch (e) {
      throw Exception('Incorrect Master Passphrase.');
    }
  }

  /// Unlock vault using Emergency Recovery Key
  Future<bool> unlockWithRecoveryKey(String recoveryKey) async {
    final envelope = await _localStorage.loadEnvelope();
    if (envelope == null || envelope.wrappedVekRecovery == null) {
      throw Exception('Vault file or recovery metadata not found.');
    }

    final recoverySaltStr = envelope.wrappedVekRecovery!['salt'] as String?;
    if (recoverySaltStr == null) {
      throw Exception('Recovery salt missing from vault.');
    }

    final recoverySalt = base64Decode(recoverySaltStr);

    try {
      final recoveryKeyBytes = await _crypto.deriveKeyArgon2id(
        passphrase: recoveryKey.trim().toUpperCase(),
        salt: recoverySalt,
      );

      final vek = await _crypto.unwrapKey(
        wrappedPayload: envelope.wrappedVekRecovery!,
        wrappingKey: recoveryKeyBytes,
      );

      final payloadStr = await _crypto.decryptString(
        encryptedPayload: envelope.encryptedPayload,
        keyBytes: vek,
      );

      _vek = vek;
      _vaultData = VaultData.deserialize(payloadStr);
      _currentEnvelope = envelope;
      _isUnlocked = true;
      _failedPinAttempts = 0;
      _stage1DeviceAuthPassed = true;
      notifyListeners();
      return true;
    } catch (e) {
      throw Exception('Invalid Emergency Recovery Key.');
    }
  }

  /// Restore vault from imported backup file
  Future<void> restoreVaultFromBackup({
    required VaultEnvelope backupEnvelope,
    required String passphraseOrRecoveryKey,
    required String newPin,
    required bool enableBiometrics,
  }) async {
    List<int>? vek;

    try {
      final masterSalt = base64Decode(backupEnvelope.kdf['salt'] as String);
      final masterKey = await _crypto.deriveKeyArgon2id(
        passphrase: passphraseOrRecoveryKey,
        salt: masterSalt,
      );

      vek = await _crypto.unwrapKey(
        wrappedPayload: backupEnvelope.wrappedVekMaster,
        wrappingKey: masterKey,
      );
    } catch (_) {
      if (backupEnvelope.wrappedVekRecovery != null) {
        final recoverySaltStr = backupEnvelope.wrappedVekRecovery!['salt'] as String?;
        if (recoverySaltStr != null) {
          final recoverySalt = base64Decode(recoverySaltStr);
          final recoveryKeyBytes = await _crypto.deriveKeyArgon2id(
            passphrase: passphraseOrRecoveryKey.trim().toUpperCase(),
            salt: recoverySalt,
          );

          vek = await _crypto.unwrapKey(
            wrappedPayload: backupEnvelope.wrappedVekRecovery!,
            wrappingKey: recoveryKeyBytes,
          );
        }
      }
    }

    if (vek == null) {
      throw Exception('Failed to decrypt backup. Incorrect Passphrase or Recovery Key.');
    }

    final payloadStr = await _crypto.decryptString(
      encryptedPayload: backupEnvelope.encryptedPayload,
      keyBytes: vek,
    );
    final restoredVaultData = VaultData.deserialize(payloadStr);

    final pinSalt = _crypto.generateRandomBytes(16);
    final pinHashBytes = await _crypto.deriveKeyArgon2id(
      passphrase: newPin,
      salt: pinSalt,
      iterations: 1,
    );
    
    await _secureStorage.savePinData(
      pinHash: base64Encode(pinHashBytes),
      pinSalt: base64Encode(pinSalt),
    );

    if (enableBiometrics) {
      final biometricSecretBytes = _crypto.generateRandomBytes(32);
      final biometricSecretStr = base64Encode(biometricSecretBytes);
      final mfaSalt = _crypto.generateRandomBytes(16);
      final mfaKey = await _crypto.deriveKeyArgon2id(
        passphrase: '$biometricSecretStr:$newPin',
        salt: mfaSalt,
      );
      final wrappedVekBiometric = await _crypto.wrapKey(
        vek: vek,
        wrappingKey: mfaKey,
      );
      wrappedVekBiometric['salt'] = base64Encode(mfaSalt);

      await _secureStorage.saveBiometricLocalSecret(biometricSecretStr);
      await _secureStorage.saveWrappedVekBiometric(jsonEncode(wrappedVekBiometric));
      await _secureStorage.deleteWrappedVekLocal();
    } else {
      final pinKey = await _crypto.deriveKeyArgon2id(
        passphrase: newPin,
        salt: pinSalt,
      );
      final wrappedVekLocal = await _crypto.wrapKey(
        vek: vek,
        wrappingKey: pinKey,
      );
      
      await _secureStorage.saveWrappedVekLocal(jsonEncode(wrappedVekLocal));
      await _secureStorage.deleteBiometricLocalSecret();
      await _secureStorage.deleteWrappedVekBiometric();
    }

    await _secureStorage.setBiometricsEnabled(enableBiometrics);

    await _localStorage.saveEnvelope(backupEnvelope);

    _vek = vek;
    _vaultData = restoredVaultData;
    _currentEnvelope = backupEnvelope;
    _isVaultCreated = true;
    _isUnlocked = true;
    _biometricEnabled = enableBiometrics;
    _failedPinAttempts = 0;
    _stage1DeviceAuthPassed = true;
    notifyListeners();
  }

  /// Lock vault and scrub memory
  void lockVault() {
    if (_vek != null) {
      _vek!.fillRange(0, _vek!.length, 0);
      _vek = null;
    }
    _vaultData = null;
    _isUnlocked = false;
    _stage1DeviceAuthPassed = false;
    _stage1BiometricSecret = null;
    notifyListeners();
  }

  /// Save changes to the vault
  Future<void> saveVaultData(VaultData newData) async {
    if (!_isUnlocked || _vek == null || _currentEnvelope == null) {
      throw Exception('Cannot save vault: Vault is locked.');
    }

    final encryptedPayload = await _crypto.encryptString(
      text: newData.serialize(),
      keyBytes: _vek!,
    );

    final updatedEnvelope = VaultEnvelope(
      version: _currentEnvelope!.version,
      magic: _currentEnvelope!.magic,
      kdf: _currentEnvelope!.kdf,
      wrappedVekMaster: _currentEnvelope!.wrappedVekMaster,
      wrappedVekRecovery: _currentEnvelope!.wrappedVekRecovery,
      encryptedPayload: encryptedPayload,
      createdIso: _currentEnvelope!.createdIso,
      updatedIso: DateTime.now().toIso8601String(),
    );

    await _localStorage.saveEnvelope(updatedEnvelope);
    _currentEnvelope = updatedEnvelope;
    _vaultData = newData;
    notifyListeners();
  }

  /// Securely enable or disable biometric auth requiring current PIN
  Future<void> setBiometricsEnabled(bool enabled, String pin) async {
    if (!_isUnlocked || _vek == null) {
      throw Exception('Vault must be unlocked to change biometric settings.');
    }
    
    // 1. Verify PIN before allowing toggle
    final pinSaltStr = await _secureStorage.getPinSalt();
    final pinHashStr = await _secureStorage.getPinHash();
    if (pinSaltStr == null || pinHashStr == null) {
       throw Exception('Local PIN data corrupted or missing.');
    }
    
    final pinSalt = base64Decode(pinSaltStr);
    final attemptedHashBytes = await _crypto.deriveKeyArgon2id(
      passphrase: pin,
      salt: pinSalt,
      iterations: 1,
    );
    
    if (base64Encode(attemptedHashBytes) != pinHashStr) {
      throw Exception('Incorrect PIN.');
    }
    
    // 2. Perform Toggle and Re-wrap
    if (enabled) {
      final biometricSecretBytes = _crypto.generateRandomBytes(32);
      final biometricSecretStr = base64Encode(biometricSecretBytes);
      final mfaSalt = _crypto.generateRandomBytes(16);
      final mfaKey = await _crypto.deriveKeyArgon2id(
        passphrase: '$biometricSecretStr:$pin',
        salt: mfaSalt,
      );
      final wrappedVekBiometric = await _crypto.wrapKey(
        vek: _vek!,
        wrappingKey: mfaKey,
      );
      wrappedVekBiometric['salt'] = base64Encode(mfaSalt);

      await _secureStorage.saveBiometricLocalSecret(biometricSecretStr);
      await _secureStorage.saveWrappedVekBiometric(jsonEncode(wrappedVekBiometric));
      await _secureStorage.deleteWrappedVekLocal();
    } else {
      final pinKey = await _crypto.deriveKeyArgon2id(
        passphrase: pin,
        salt: pinSalt,
      );
      final wrappedVekLocal = await _crypto.wrapKey(
        vek: _vek!,
        wrappingKey: pinKey,
      );
      
      await _secureStorage.saveWrappedVekLocal(jsonEncode(wrappedVekLocal));
      await _secureStorage.deleteBiometricLocalSecret();
      await _secureStorage.deleteWrappedVekBiometric();
    }
    
    await _secureStorage.setBiometricsEnabled(enabled);
    _biometricEnabled = enabled;
    notifyListeners();
  }

  Future<void> setLockTimeoutMinutes(int minutes) async {
    await _secureStorage.setLockTimeoutMinutes(minutes);
    _lockTimeoutMinutes = minutes;
    notifyListeners();
  }

  /// Export backup file
  Future<String?> exportBackup() async {
    if (_currentEnvelope == null) throw Exception('No vault envelope available.');
    return await _backupService.exportBackup(_currentEnvelope!);
  }

  /// Wipe entire vault from device
  Future<void> wipeVault() async {
    await _localStorage.wipeVaultFile();
    await _secureStorage.clearAll();
    lockVault();
    _isVaultCreated = false;
    _currentEnvelope = null;
    notifyListeners();
  }
}
