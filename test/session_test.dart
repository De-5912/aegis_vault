import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aegis_vault/core/crypto/vault_envelope.dart';
import 'package:aegis_vault/core/security/auth_service.dart';
import 'package:aegis_vault/core/storage/local_storage_service.dart';
import 'package:aegis_vault/core/storage/secure_storage_service.dart';
import 'package:aegis_vault/shared/models/secure_note_item.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryStore extends SecureStorageService {
  final values = <String, String>{};
  bool failRead = false;
  @override
  Future<String?> read(String key) async =>
      failRead && key.startsWith('profile_') ? null : values[key];
  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    values.remove(key);
  }

  @override
  Future<void> clearAll() async {
    values.clear();
  }
}

class FakeDevice extends DeviceAccess {
  bool allow = true;
  Completer<void>? pause;
  @override
  Future<bool> available() async => true;
  @override
  Future<String> seal(String slot, Uint8List secret) async =>
      base64Encode(secret);
  @override
  Future<String> open(String slot, String sealed) async {
    await pause?.future;
    if (!allow) throw StateError('denied');
    return sealed;
  }

  @override
  Future<void> remove(String slot) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late LocalStorageService disk;
  late AuthService auth;
  late MemoryStore secure;
  late FakeDevice device;
  const master = '  sample-with-hyphens-is-a-master  ';
  const pin = '001122';
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('aegis-synthetic-');
    disk = LocalStorageService(directory: directory);
    secure = MemoryStore();
    device = FakeDevice();
    auth = AuthService(storage: disk, device: device, secure: secure);
    await auth.init();
  });
  tearDown(() async {
    auth.dispose();
    await directory.delete(recursive: true);
  });
  Future<void> create({bool device = false}) => auth.createVault(
    masterPassphrase: master,
    pin: pin,
    enableBiometrics: device,
  );
  Future<void> add(String id) => auth.update(
    (data) => data.copyWith(
      notes: [
        ...data.notes,
        SecureNoteItem(id: id, title: 'test', content: 'synthetic content'),
      ],
    ),
  );
  test(
    'device denial and a late prompt cannot open a locked session',
    () async {
      await create(device: true);
      final recovery = auth.emergency!;
      auth.lockVault();
      expect(auth.vaultData, isNull);
      expect(auth.emergency, isNull);
      await expectLater(auth.exportBackup(), throwsStateError);
      device.allow = false;
      await expectLater(auth.unlock(Access.pin, pin), throwsStateError);
      expect(auth.isUnlocked, isFalse);
      device.allow = true;
      device.pause = Completer<void>();
      final pending = auth.unlock(Access.pin, pin);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      auth.lockVault();
      device.pause!.complete();
      await expectLater(pending, throwsStateError);
      await auth.unlock(Access.emergency, recovery.toLowerCase());
      auth.lockVault();
      await auth.unlock(Access.master, master);
      auth.lockVault();
      await auth.unlock(Access.pin, pin);
      expect(auth.isUnlocked, isTrue);
    },
  );
  test(
    'queued edits, interrupted promotion and previous generation recovery',
    () async {
      await create();
      await Future.wait([add('a'), add('b')]);
      final snapshot = (await disk.loadEnvelope())!;
      expect(snapshot.serialize(), isNot(contains('synthetic content')));
      expect(auth.vaultData!.notes.length, 2);
      final file = File('${directory.path}/aegis_vault.db');
      await file.writeAsString('damaged');
      auth.lockVault();
      await expectLater(
        auth.unlock(Access.master, master),
        throwsFormatException,
      );
      await auth.restore(
        backup: null,
        proof: master,
        access: Access.master,
        newPin: pin,
        device: false,
      );
      expect(auth.vaultData!.notes.single.id, 'a');
      await expectLater(
        disk.saveEnvelope(
          snapshot,
          beforeCommit: () => throw StateError('interrupted'),
        ),
        throwsStateError,
      );
      expect((await disk.loadEnvelope())!.localSlot, isNot(snapshot.localSlot));
      await file.delete();
      expect(await disk.hasVaultFile(), isTrue);
      expect((await disk.loadEnvelope())!.localSlot, isNot(snapshot.localSlot));
    },
  );
  test('failed profile readback leaves old access usable and successful replacement retires it', () async {
    await create();
    final original = Map.of(secure.values);
    secure.failRead = true;
    await expectLater(
      auth.changeAccess(master, Access.master, '123456', true),
      throwsStateError,
    );
    expect(secure.values, original);
    secure.failRead = false;
    auth.lockVault();
    await auth.unlock(Access.pin, pin);
    await auth.changeAccess(master, Access.master, '123456', true);
    expect(
      secure.values.keys.toSet().intersection(original.keys.toSet()),
      isEmpty,
    );
    auth.lockVault();
    await expectLater(auth.unlock(Access.pin, pin), throwsA(anything));
    await auth.unlock(Access.pin, '123456');
  });
  test(
    'portable restore checks MAC and credential before replacing active data',
    () async {
      await create();
      final emergency = auth.emergency!;
      final backup = (await disk.loadEnvelope())!.withSlot(null);
      await add('a');
      final original = (await disk.loadEnvelope())!.serialize();
      final damaged = VaultEnvelope.deserialize(backup.serialize());
      damaged.encryptedPayload['mac'] = base64Encode(List.filled(16, 0));
      Future<void> import(VaultEnvelope e, String proof) => auth.restore(
        backup: e,
        proof: proof,
        access: Access.emergency,
        newPin: '998877',
        device: false,
      );
      await expectLater(import(damaged, emergency), throwsA(anything));
      await expectLater(import(backup, 'bad'), throwsA(anything));
      expect((await disk.loadEnvelope())!.serialize(), original);
      await import(backup, emergency);
      expect(auth.vaultData!.notes, isEmpty);
      auth.lockVault();
      await auth.unlock(Access.pin, '998877');
    },
  );
  test(
    'v1 local PIN survives upgrade and explicit verified migration',
    () async {
      await create();
      final original = (await disk.loadEnvelope())!;
      final old = (await secure.profile(original.localSlot))!;
      secure.values
        ..clear()
        ..addAll({
          'biometrics_enabled': 'false',
          'local_pin_salt': old['salt'],
          'wrapped_vek_local': jsonEncode(old['wrap']),
          'local_pin_hash': 'obsolete',
        });
      await disk.saveEnvelope(original.withSlot(null));
      auth.lockVault();
      await auth.unlock(Access.pin, pin);
      expect(auth.legacy, true);
      await auth.changeAccess(pin, Access.pin, '123456', false);
      expect(secure.values.containsKey('local_pin_hash'), false);
      auth.lockVault();
      await auth.unlock(Access.pin, '123456');
      expect(auth.legacy, false);
    },
  );
  test('disaster import preserves unreadable bytes and refuses a healthy locked vault', () async {
    await create();
    final backup = (await disk.loadEnvelope())!.withSlot(null);
    auth.lockVault();
    Future<void> restore() => auth.restore(
      backup: backup,
      access: Access.master,
      proof: master,
      newPin: pin,
      device: false,
    );
    await expectLater(restore(), throwsStateError);
    final file = File('${directory.path}/aegis_vault.db');
    await file.writeAsString('unexpected bytes');
    await auth.init();
    expect(auth.unreadable, isTrue);
    await restore();
    expect(auth.unreadable, isFalse);
    final preserved = directory.listSync().whereType<File>().singleWhere(
      (f) => f.path.contains('.saved.'),
    );
    expect(await preserved.readAsString(), 'unexpected bytes');
    await add('new');
    await expectLater(disk.wipeVaultFile(backup), throwsStateError);
    await auth.wipeVault(master, Access.master);
    expect(await disk.hasVaultFile(), isFalse);
    expect(secure.values, isEmpty);
    expect(auth.vaultData, isNull);
  });
  test(
    'PIN cooldown blocks further local attempts and master recovery clears it',
    () async {
      await create();
      auth.lockVault();
      for (var i = 0; i < 5; i++) {
        await expectLater(auth.unlock(Access.pin, '000000'), throwsA(anything));
      }
      expect(auth.waitSeconds, greaterThan(0));
      await expectLater(auth.unlock(Access.pin, pin), throwsStateError);
      await auth.unlock(Access.master, master);
      expect(auth.waitSeconds, 0);
    },
  );
  test('Android read-only channel reply is usable and malformed replies fail closed', () {
    final bytes = Uint8List.fromList(List.generate(32, (i) => i))
        .asUnmodifiableView();
    expect(DeviceAccess.encodeDeviceSecret(bytes), base64Encode(bytes));
    expect(
      () => DeviceAccess.encodeDeviceSecret(Uint8List(0)),
      throwsStateError,
    );
    expect(() => DeviceAccess.encodeDeviceSecret(null), throwsStateError);
  });
  test('unsupported KDF is rejected before derivation', () async {
    await create();
    final e = (await disk.loadEnvelope())!;
    e.kdf['memoryKb'] = 999999999;
    expect(
      () => VaultEnvelope.deserialize(e.serialize()),
      throwsFormatException,
    );
  });
}
