import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/foundation.dart';

import '../crypto/crypto_service.dart';
import '../crypto/vault_envelope.dart';
import '../storage/secure_storage_service.dart';
import '../storage/local_storage_service.dart';
import '../storage/backup_service.dart';
import '../utilities/clipboard_service.dart';
import '../../shared/models/vault_data.dart';

enum Access { pin, master, emergency }

void _clear(List<int> bytes) => bytes.fillRange(0, bytes.length, 0);

Future<VaultData> _decode(Map<String, dynamic> payload, List<int> key) =>
    Isolate.run(() async {
      return VaultData.deserialize(
        await CryptoService().decryptString(
          encryptedPayload: payload,
          keyBytes: key,
        ),
      );
    });
Future<Map<String, String>> _encode(VaultData data, List<int> key) =>
    Isolate.run(() async {
      return CryptoService().encryptString(
        text: data.serialize(),
        keyBytes: key,
      );
    });

class AuthService extends ChangeNotifier {
  AuthService({
    LocalStorageService? storage,
    SecureStorageService? secure,
    DeviceAccess? device,
    CryptoService? crypto,
  }) : _local = storage ?? LocalStorageService(),
       _secure = secure ?? SecureStorageService(),
       _device = device ?? DeviceAccess(),
       _crypto = crypto ?? CryptoService();

  final LocalStorageService _local;
  final SecureStorageService _secure;
  final DeviceAccess _device;
  final CryptoService _crypto;

  bool isInitialized = false,
      isVaultCreated = false,
      biometricAvailable = false,
      biometricEnabled = false,
      legacy = false,
      startupError = false,
      cleanupWarning = false;
  int lockTimeoutMinutes = 5;
  int _epoch = 0;
  int get epoch => _epoch;
  List<int>? _vek;
  VaultData? _data;
  VaultEnvelope? _current;
  VaultEnvelope? pendingImport;
  VaultEnvelope? _damaged;
  bool unreadable = false;
  void selectImport(VaultEnvelope? file) {
    pendingImport = file;
    notifyListeners();
  }

  String? _emergency;
  String? get emergency => _emergency;
  VaultData? get vaultData => _data;
  bool get isUnlocked => _vek != null;
  bool get hasRecovery => _current?.wrappedVekRecovery != null;
  int _attempts = 0;
  DateTime? _retry;
  int get waitSeconds => _retry == null
      ? 0
      : (_retry!.difference(DateTime.now()).inMilliseconds / 1000).ceil().clamp(
          0,
          30,
        );
  Future<void> _tail = Future.value();

  Future<void> init() async {
    try {
      isVaultCreated = await _local.hasVaultFile();
      startupError = false;
    } catch (_) {
      startupError = true;
    }
    try {
      biometricAvailable = await _device.available();
    } catch (_) {
      biometricAvailable = false;
    }
    if (isVaultCreated) {
      try {
        final env = await _local.loadEnvelope();
        legacy = env?.localSlot == null;
        try {
          biometricEnabled =
              (await _secure.profile(env?.localSlot))?['device'] == true;
        } catch (_) {
          /* Portable recovery remains available. */
        }
      } on FormatException {
        unreadable = true;
      } catch (_) {
        startupError = true;
      }
    }
    try {
      final n = int.tryParse(await _secure.read('lock_timeout_minutes') ?? '');
      if (n != null && n >= 1 && n <= 60) lockTimeoutMinutes = n;
    } catch (_) {
      /* Keep independent recovery available. */
    }
    isInitialized = true;
    notifyListeners();
  }

  void _check(int token) {
    if (token != _epoch) throw StateError('Session ended');
  }

  Future<T> _serial<T>(Future<T> Function(int) action) {
    final token = _epoch;
    final job = _tail.then((_) {
      _check(token);
      return action(token);
    });
    _tail = job.then<void>((_) {}, onError: (Object _) {});
    return job;
  }

  void _reset() {
    _epoch++;
    if (_vek != null) _clear(_vek!);
    _vek = null;
    _data = null;
    _current = null;
    _emergency = null;
    unawaited(ClipboardService.clear());
  }

  void lockVault() {
    _reset();
    notifyListeners();
  }

  @override
  void dispose() {
    _reset();
    super.dispose();
  }

  void _publish(
    int token,
    VaultEnvelope env,
    List<int> key,
    VaultData data, {
    String? emergency,
  }) {
    _check(token);
    _reset();
    unreadable = false;
    _damaged = null;
    _current = env;
    _vek = Uint8List.fromList(key);
    _data = data;
    legacy = env.localSlot == null;
    _attempts = 0;
    _retry = null;
    _emergency = emergency;
    isVaultCreated = true;
    notifyListeners();
  }

  void dismissEmergency() {
    _emergency = null;
    notifyListeners();
  }

  Future<Map<String, String>> _wrap(String phrase, List<int> key) async {
    final salt = _crypto.generateRandomBytes(16);
    final derived = await _crypto.deriveKeyArgon2id(
      passphrase: phrase,
      salt: salt,
    );
    try {
      final box = await _crypto.wrapKey(vek: key, wrappingKey: derived);
      box['salt'] = base64Encode(salt);
      return box;
    } finally {
      _clear(derived);
    }
  }

  Future<List<int>> _unwrap(
    Map<String, dynamic> box,
    String phrase,
    String salt,
  ) async {
    final derived = await _crypto.deriveKeyArgon2id(
      passphrase: phrase,
      salt: base64Decode(salt),
    );
    try {
      return Uint8List.fromList(
        await _crypto.unwrapKey(wrappedPayload: box, wrappingKey: derived),
      );
    } finally {
      _clear(derived);
    }
  }

  Future<List<int>> _portable(
    VaultEnvelope env,
    String text,
    Access access,
  ) async {
    env.validate();
    if (access == Access.master) {
      return _unwrap(env.wrappedVekMaster, text, env.kdf['salt']);
    }
    final box = env.wrappedVekRecovery;
    if (access != Access.emergency || box == null) {
      throw StateError('Use a recovery method');
    }
    return _unwrap(box, text.trim().toUpperCase(), box['salt']);
  }

  Future<List<int>> _pin(String? slot, String pin, int token) async {
    if (waitSeconds > 0) throw StateError('Please wait');
    final profile = await _secure.profile(slot);
    if (profile == null) {
      throw StateError('Reset local access with the master passphrase');
    }
    String phrase = pin;
    if (profile['device'] == true) {
      _check(token);
      String secret;
      if (slot == null) {
        await _device.prompt();
        secret = (await _secure.read('biometric_local_secret'))!;
      } else {
        secret = await _device.open(slot, profile['sealed']);
      }
      if (base64Decode(secret).length != 32) {
        throw StateError('Device secret missing');
      }
      phrase = '$secret:$pin';
    }
    _check(token);
    try {
      return await _unwrap(profile['wrap'], phrase, profile['salt']);
    } catch (_) {
      if (++_attempts >= 5) {
        _retry = DateTime.now().add(const Duration(seconds: 30));
      }
      rethrow;
    }
  }

  Future<void> unlock(Access access, String text) => _serial((token) async {
    if (isUnlocked) throw StateError('Already open');
    final env = (await _local.loadEnvelope())!;
    final key = access == Access.pin
        ? await _pin(env.localSlot, text, token)
        : await _portable(env, text, access);
    try {
      late VaultData data;
      try {
        data = await _decode(env.encryptedPayload, key);
      } catch (_) {
        _check(token);
        _damaged = env;
        unreadable = true;
        notifyListeners();
        rethrow;
      }
      try {
        biometricEnabled =
            (await _secure.profile(env.localSlot))?['device'] == true;
      } catch (_) {
        biometricEnabled = false;
      }
      _publish(token, env, key, data);
    } finally {
      _clear(key);
    }
  });

  Future<void> _verify(int token, String value, Access access) async {
    final env = _current!;
    final key = access == Access.pin
        ? await _pin(env.localSlot, value, token)
        : await _portable(env, value, access);
    try {
      _check(token);
      if (!listEquals(key, _vek)) throw StateError('Wrong vault');
    } finally {
      _clear(key);
    }
  }

  Future<void> verify(String value, Access access) =>
      _serial((token) => _verify(token, value, access));

  Future<void> _retire(String? slot) async {
    try {
      await _secure.retire(slot);
      if (slot != null) await _device.remove(slot);
    } catch (_) {
      cleanupWarning = true;
    }
  }

  // The envelope is the commit point. Only activate a profile after a
  // fresh secure-store read and the actual PIN/device unwrap both succeed.
  Future<VaultEnvelope> _install(
    int token,
    VaultEnvelope env,
    List<int> key,
    String pin,
    bool device, {
    bool recovery = false,
  }) async {
    if (!RegExp(r'^\d{6,12}$').hasMatch(pin)) {
      throw const FormatException('Invalid PIN');
    }
    if (device && !biometricAvailable) throw StateError('Device unavailable');
    final old = _current ?? _damaged;
    final slot = _crypto
        .generateRandomBytes(16)
        .map((n) => n.toRadixString(16).padLeft(2, '0'))
        .join();
    final next = env.withSlot(slot);
    final profile = <String, dynamic>{'version': 2, 'device': device};
    _check(token);
    try {
      var phrase = pin;
      if (device) {
        final secret = Uint8List.fromList(_crypto.generateRandomBytes(32));
        try {
          profile['sealed'] = await _device.seal(slot, secret);
          phrase = '${base64Encode(secret)}:$pin';
        } finally {
          _clear(secret);
        }
      }
      final box = await _wrap(phrase, key);
      profile['wrap'] = box;
      profile['salt'] = box['salt'];
      _check(token);
      await _secure.write('profile_$slot', jsonEncode(profile));
      final proof = await _pin(slot, pin, token);
      try {
        if (!listEquals(proof, key)) throw StateError('Verification failed');
      } finally {
        _clear(proof);
      }
      _check(token);
      await _local.saveEnvelope(
        next,
        expected: old,
        creating: !isVaultCreated,
        recovering: recovery,
        requireDamaged: recovery && old == null && unreadable,
        beforeCommit: () => _check(token),
      );
    } catch (_) {
      await _retire(slot);
      rethrow;
    }
    isVaultCreated = true;
    biometricEnabled = device;
    legacy = false;
    if (old != null) {
      await _retire(old.localSlot);
    } else if (recovery && !unreadable) {
      await _retire(env.localSlot);
    } else if (recovery) {
      cleanupWarning = true;
    }
    if (token != _epoch) notifyListeners();
    _attempts = 0;
    _retry = null;
    return next;
  }

  Future<void> createVault({
    required String masterPassphrase,
    required String pin,
    required bool enableBiometrics,
  }) => _serial((token) async {
    if (isVaultCreated || masterPassphrase.trim().length < 14) {
      throw StateError('Cannot create vault');
    }
    final key = _crypto.generateRandomBytes(32);
    try {
      final master = await _wrap(masterPassphrase, key);
      final salt = master.remove('salt')!;
      final emergency = _crypto.generateEmergencyRecoveryKey();
      final recovery = await _wrap(emergency, key);
      final now = DateTime.now().toUtc().toIso8601String();
      final data = VaultData();
      final env = VaultEnvelope(
        version: 1,
        magic: VaultEnvelope.currentMagic,
        kdf: {
          'algorithm': 'Argon2id',
          'salt': salt,
          'memoryKb': 65536,
          'iterations': 3,
          'parallelism': 1,
        },
        wrappedVekMaster: master,
        wrappedVekRecovery: recovery,
        encryptedPayload: await _encode(data, key),
        createdIso: now,
        updatedIso: now,
      );
      final installed = await _install(token, env, key, pin, enableBiometrics);
      _publish(token, installed, key, data, emergency: emergency);
    } finally {
      _clear(key);
    }
  });

  Future<void> changeAccess(
    String proof,
    Access access,
    String newPin,
    bool device,
  ) => _serial((token) async {
    await _verify(token, proof, access);
    _check(token);
    final next = await _install(token, _current!, _vek!, newPin, device);
    _check(token);
    _current = next;
    notifyListeners();
  });

  Future<void> restore({
    required VaultEnvelope? backup,
    required String proof,
    required Access access,
    required String newPin,
    required bool device,
  }) => _serial((token) async {
    if (isVaultCreated && !isUnlocked && !unreadable && backup != null) {
      throw StateError('Unlock before replacing');
    }
    final env = backup ?? (await _local.previous())!;
    final key = await _portable(env, proof, access);
    try {
      final data = await _decode(env.encryptedPayload, key);
      final next = await _install(
        token,
        env,
        key,
        newPin,
        device,
        recovery: backup == null || unreadable,
      );
      pendingImport = null;
      _publish(token, next, key, data);
    } finally {
      _clear(key);
    }
  });

  Future<void> update(VaultData Function(VaultData) change) =>
      _serial((token) async {
        final env = _current!;
        final data = change(_data!);
        final box = await _encode(data, _vek!);
        _check(token);
        final next = VaultEnvelope(
          version: env.version,
          magic: env.magic,
          localSlot: env.localSlot,
          kdf: env.kdf,
          wrappedVekMaster: env.wrappedVekMaster,
          wrappedVekRecovery: env.wrappedVekRecovery,
          encryptedPayload: box,
          createdIso: env.createdIso,
          updatedIso: DateTime.now().toUtc().toIso8601String(),
        );
        await _local.saveEnvelope(
          next,
          expected: env,
          beforeCommit: () => _check(token),
        );
        _check(token);
        _data = data;
        _current = next;
        notifyListeners();
      });

  Future<void> setLockTimeoutMinutes(int minutes) async {
    if (!isUnlocked || minutes < 1 || minutes > 60) throw ArgumentError();
    await _secure.write('lock_timeout_minutes', '$minutes');
    lockTimeoutMinutes = minutes;
    notifyListeners();
  }

  Future<String?> exportBackup() async {
    if (!isUnlocked) throw StateError('Locked');
    return BackupService().exportBackup(_current!);
  }

  Future<void> wipeVault(String proof, Access access) => _serial((token) async {
    await _verify(token, proof, access);
    _check(token);
    final slot = _current!.localSlot;
    await _local.wipeVaultFile(_current!);
    _reset();
    pendingImport = null;
    isVaultCreated = false;
    biometricEnabled = false;
    notifyListeners();
    await _retire(slot);
    await _secure.clearAll();
  });
}
