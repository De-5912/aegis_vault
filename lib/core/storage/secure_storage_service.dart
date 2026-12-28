import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class SecureStorageService {
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: false),
  );
  Future<String?> read(String key) => _storage.read(key: key);
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
  Future<void> remove(String key) => _storage.delete(key: key);
  Future<void> clearAll() => _storage.deleteAll();

  Future<Map<String, dynamic>?> profile(String? slot) async {
    if (slot != null) {
      final raw = await read('profile_$slot');
      if (raw == null) return null;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      if (data['version'] != 2 || data['device'] is! bool) {
        throw const FormatException();
      }
      return data;
    }
    // Original v1 storage used separate values and could have both wraps.
    final flag = await read('biometrics_enabled');
    if (flag != 'true' && flag != 'false') return null;
    final device = flag == 'true';
    final raw = await read(
      device ? 'wrapped_vek_biometric' : 'wrapped_vek_local',
    );
    if (raw == null) return null;
    final wrap = jsonDecode(raw) as Map<String, dynamic>;
    return {
      'version': 1,
      'device': device,
      'wrap': wrap,
      'salt': device ? wrap['salt'] : await read('local_pin_salt'),
    };
  }

  Future<void> retire(String? slot) async {
    if (slot != null) {
      await remove('profile_$slot');
    } else {
      for (final name in [
        'wrapped_vek_local',
        'local_pin_hash',
        'wrapped_vek_biometric',
        'biometric_local_secret',
        'local_pin_salt',
        'biometrics_enabled',
      ]) {
        await remove(name);
      }
    }
  }
}

class DeviceAccess {
  static const channel = MethodChannel('aegis/device');
  final _auth = LocalAuthentication();

  Future<bool> available() async => Platform.isAndroid
      ? await channel.invokeMethod<bool>('available') == true
      : await _auth.isDeviceSupported();

  Future<void> prompt() async {
    if (!await _auth.authenticate(
      localizedReason: 'Verify access to Aegis Vault',
    )) {
      throw StateError('Device verification cancelled');
    }
  }

  Future<String> seal(String slot, Uint8List secret) async {
    if (!Platform.isAndroid) return base64Encode(secret);
    final result = await channel.invokeMethod<Uint8List>('seal', {
      'slot': slot,
      'data': secret,
    });
    return base64Encode(result!);
  }

  Future<String> open(String slot, String sealed) async {
    if (!Platform.isAndroid) {
      await prompt();
      return sealed;
    }
    final bytes = await channel.invokeMethod<Uint8List>('open', {
      'slot': slot,
      'data': base64Decode(sealed),
    });
    // Flutter owns the method channel buffer and may return a read-only view.
    return encodeDeviceSecret(bytes);
  }

  static String encodeDeviceSecret(Uint8List? bytes) {
    if (bytes == null || bytes.length != 32) {
      throw StateError('Invalid device response');
    }
    return base64Encode(bytes);
  }

  Future<void> remove(String slot) async {
    if (Platform.isAndroid) {
      await channel.invokeMethod<void>('remove', {'slot': slot});
    }
  }
}
