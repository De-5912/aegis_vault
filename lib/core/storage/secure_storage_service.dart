import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(),
    wOptions: WindowsOptions(),
    lOptions: LinuxOptions(),
  );

  static const String _keyWrappedVekLocal = 'wrapped_vek_local';
  static const String _keyWrappedVekBiometric = 'wrapped_vek_biometric';
  static const String _keyBiometricLocalSecret = 'biometric_local_secret';
  static const String _keyPinHash = 'local_pin_hash';
  static const String _keyPinSalt = 'local_pin_salt';
  static const String _keyBiometricsEnabled = 'biometrics_enabled';
  static const String _keyLockTimeoutMinutes = 'lock_timeout_minutes';
  static const String _keyThemeMode = 'theme_mode';

  Future<void> saveWrappedVekLocal(String jsonPayload) async {
    await _storage.write(key: _keyWrappedVekLocal, value: jsonPayload);
  }

  Future<String?> getWrappedVekLocal() async {
    return await _storage.read(key: _keyWrappedVekLocal);
  }

  Future<void> deleteWrappedVekLocal() async {
    await _storage.delete(key: _keyWrappedVekLocal);
  }

  Future<void> saveWrappedVekBiometric(String jsonPayload) async {
    await _storage.write(key: _keyWrappedVekBiometric, value: jsonPayload);
  }

  Future<String?> getWrappedVekBiometric() async {
    return await _storage.read(key: _keyWrappedVekBiometric);
  }

  Future<void> deleteWrappedVekBiometric() async {
    await _storage.delete(key: _keyWrappedVekBiometric);
  }

  Future<void> saveBiometricLocalSecret(String secret) async {
    await _storage.write(key: _keyBiometricLocalSecret, value: secret);
  }

  Future<String?> getBiometricLocalSecret() async {
    return await _storage.read(key: _keyBiometricLocalSecret);
  }

  Future<void> deleteBiometricLocalSecret() async {
    await _storage.delete(key: _keyBiometricLocalSecret);
  }

  Future<void> savePinData({required String pinHash, required String pinSalt}) async {
    await _storage.write(key: _keyPinHash, value: pinHash);
    await _storage.write(key: _keyPinSalt, value: pinSalt);
  }

  Future<String?> getPinHash() async {
    return await _storage.read(key: _keyPinHash);
  }

  Future<String?> getPinSalt() async {
    return await _storage.read(key: _keyPinSalt);
  }

  Future<void> setBiometricsEnabled(bool enabled) async {
    await _storage.write(key: _keyBiometricsEnabled, value: enabled.toString());
  }

  Future<bool> isBiometricsEnabled() async {
    final val = await _storage.read(key: _keyBiometricsEnabled);
    return val == 'true';
  }

  Future<void> setLockTimeoutMinutes(int minutes) async {
    await _storage.write(key: _keyLockTimeoutMinutes, value: minutes.toString());
  }

  Future<int> getLockTimeoutMinutes() async {
    final val = await _storage.read(key: _keyLockTimeoutMinutes);
    return int.tryParse(val ?? '5') ?? 5;
  }

  Future<void> setThemeMode(String mode) async {
    await _storage.write(key: _keyThemeMode, value: mode);
  }

  Future<String> getThemeMode() async {
    final val = await _storage.read(key: _keyThemeMode);
    return val ?? 'dark';
  }

  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
