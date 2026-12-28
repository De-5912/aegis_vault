import 'package:flutter/material.dart';
import 'package:aegis_vault/core/security/auth_service.dart';
import 'package:aegis_vault/core/storage/local_storage_service.dart';
import 'package:aegis_vault/core/storage/secure_storage_service.dart';
import 'package:aegis_vault/shared/models/secure_note_item.dart';
import 'package:aegis_vault/app/app.dart';

import 'dart:io';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      home: Scaffold(body: Center(child: Text("Isolated Android smoke test"))),
    ),
  );
  var step = 'init';
  try {
    if (!Platform.isAndroid ||
        !const bool.fromEnvironment('AEGIS_DISPOSABLE_EMULATOR')) {
      throw StateError('Run only on a disposable emulator');
    }
    final disk = LocalStorageService(
      directory: await Directory.systemTemp.createTemp('avsmoke'),
    );
    final a = AuthService(storage: disk);
    await a.init();
    if (a.isVaultCreated || a.startupError) {
      throw StateError('Storage inaccessible');
    }
    final native = await DeviceAccess().available();
    debugPrint('AegisSmoke initialized deviceAvailable=$native');
    if (!native) throw StateError('No device credential available');
    runApp(AegisVaultApp(service: a));
    await Future<void>.delayed(const Duration(seconds: 2));
    step = 'create';
    const master = 'synthetic offline phrase for isolated testing';
    final time = Stopwatch()..start();
    await a.createVault(
      masterPassphrase: master,
      pin: '302159',
      enableBiometrics: true,
    );
    debugPrint('AegisSmoke created ms=${time.elapsedMilliseconds}');
    final key = a.emergency!;
    step = 'write';
    await a.update(
      (v) => v.copyWith(
        notes: [
          SecureNoteItem(id: 'qa', title: 'Fixture', content: 'test value'),
        ],
      ),
    );
    final backup = (await disk.loadEnvelope())!.withSlot(null);
    a.lockVault();
    step = 'reopen';
    final b = a;
    time.reset();
    await b.unlock(Access.pin, '302159');
    if (b.vaultData!.notes.single.content != 'test value') {
      throw StateError('Wrong note');
    }
    debugPrint('AegisSmoke PIN readback ms=${time.elapsedMilliseconds}');
    debugPrint('AegisSmoke PASS verified protected read');
    b.lockVault();
    step = 'master';
    await b.unlock(Access.master, master);
    step = 'restore';
    await b.restore(
      backup: backup,
      proof: key,
      access: Access.emergency,
      newPin: '108537',
      device: false,
    );
    b.lockVault();
    await b.unlock(Access.pin, '108537');
    if (b.vaultData!.notes.single.id != 'qa') throw StateError('Wrong restore');
    debugPrint(
      'AegisSmoke PASS created saved locked reopened master emergency rePIN',
    );
    b.lockVault();
    debugPrint('AegisSmoke DONE');
  } catch (e) {
    debugPrint('AegisSmoke FAILED $step ${e.runtimeType}');
  }
}
