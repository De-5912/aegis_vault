import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/theme.dart';
import '../core/security/auth_service.dart';
import '../core/crypto/vault_envelope.dart';
import '../core/storage/backup_service.dart';
import '../shared/widgets/common.dart';

extension AccessLabel on Access {
  String get label => switch (this) {
    Access.pin => 'Vault PIN',
    Access.master => 'Master passphrase',
    Access.emergency => 'Emergency key',
  };
}

class Dial extends CustomPainter {
  const Dial();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    final r = size.shortestSide * .48;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0xff89cdb8)
      ..strokeWidth = r * .025;
    canvas.drawCircle(Offset.zero, r, line);
    for (int i = 0; i < 48; i++) {
      final major = i % 4 == 0;
      canvas.drawLine(
        Offset(0, -r * .89),
        Offset(0, -r * (major ? 0.72 : .83)),
        line..strokeWidth = r * (major ? 0.038 : .016),
      );
      canvas.rotate(pi / 24);
    }
    canvas.drawCircle(Offset.zero, r * .57, line..strokeWidth = r * .025);
    line
      ..color = const Color(0xffefcb85)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(0, -r * .1), r * .165, line);
    canvas.drawPath(
      Path()
        ..moveTo(-r * .07, 0)
        ..lineTo(-r * .14, r * .28)
        ..lineTo(r * .14, r * .28)
        ..lineTo(r * .07, 0)
        ..close(),
      line,
    );
  }

  @override
  bool shouldRepaint(Dial oldDelegate) => false;
}

class AccessScreen extends StatelessWidget {
  const AccessScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AuthService>();
    final wide = MediaQuery.sizeOf(context).width >= 820;
    final brand = ColoredBox(
      color: ink,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Flex(
            direction: wide ? Axis.vertical : Axis.horizontal,
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomPaint(
                painter: const Dial(),
                size: Size.square(wide ? 144 : 45),
              ),
              SizedBox(height: wide ? 30 : 0, width: 16),
              Flexible(
                fit: FlexFit.loose,
                child: Text(
                  'Aegis Vault',
                  style: TextStyle(
                    color: paper,
                    fontWeight: FontWeight.w600,
                    fontSize: wide ? 30 : 22,
                    letterSpacing: -.8,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final body = SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (a.startupError) ...[
              const Text('Storage unavailable', style: heading),
              const Text('Check local file access before continuing.'),
              ActionButton('Try again', a.init),
            ] else if (a.emergency != null) ...[
              const Text('Save your emergency key', style: heading),
              const SizedBox(height: 12),
              const Text(
                'Keep this key separate from your encrypted backups. Anyone with both can open your vault. You can only view this key now.',
              ),
              SecretRow('Emergency key', a.emergency!),
              const SizedBox(height: 20),
              ActionButton('I saved my key', a.dismissEmergency),
              TextButton(
                onPressed: a.lockVault,
                child: const Text('Lock vault'),
              ),
            ] else if (a.isVaultCreated)
              const AccessForm(Mode.unlock)
            else ...[
              const Text('PRIVATE  /  OFFLINE', style: eyebrow),
              const SizedBox(height: 12),
              const Text('Your personal vault', style: heading),
              const SizedBox(height: 12),
              const Text(
                'Keep passwords, bank accounts, cards and notes together on this device. You control the only copies and recovery keys.',
                style: TextStyle(fontSize: 16, height: 1.5, color: muted),
              ),
              const SizedBox(height: 28),
              ActionButton(
                'Create vault',
                () => openAccess(context, Mode.create),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => openAccess(context, Mode.restore),
                child: const Text('Restore from backup'),
              ),
            ],
          ],
        ),
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: wide
            ? Row(
                children: [
                  Expanded(flex: 4, child: brand),
                  Expanded(flex: 6, child: Center(child: body)),
                ],
              )
            : Column(
                children: [
                  if (MediaQuery.sizeOf(context).height -
                          MediaQuery.viewInsetsOf(context).bottom >
                      450)
                    brand,
                  Expanded(child: Center(child: body)),
                ],
              ),
      ),
    );
  }
}

enum Mode { unlock, create, restore, previous, change, wipe, verify }

Future<bool?> openAccess(BuildContext context, Mode mode) =>
    Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => Sheet(
          switch (mode) {
            Mode.create => 'Create vault',
            Mode.restore => 'Restore backup',
            Mode.previous => 'Previous version',
            Mode.change => 'Change local access',
            Mode.wipe => 'Erase vault',
            _ => 'Verify access',
          },
          AccessForm(mode),
          lock: context.read<AuthService>().isUnlocked,
          width: 440,
        ),
      ),
    );

class AccessForm extends StatefulWidget {
  const AccessForm(this.mode, {super.key});
  final Mode mode;
  @override
  State<AccessForm> createState() => _AccessForm();
}

class _AccessForm extends State<AccessForm> {
  final form = GlobalKey<FormState>();
  final proof = TextEditingController(),
      again = TextEditingController(),
      pin = TextEditingController(),
      repeat = TextEditingController();
  late Access access;
  bool device = false, busy = false;
  String? error;
  VaultEnvelope? backup;
  Mode get mode => widget.mode;
  bool get importing => mode == Mode.restore || mode == Mode.previous;
  bool get setting => importing || mode == Mode.create || mode == Mode.change;
  @override
  void initState() {
    super.initState();
    final a = context.read<AuthService>();
    backup = a.pendingImport;
    access = importing || mode == Mode.create || mode == Mode.wipe
        ? Access.master
        : Access.pin;
    device = a.biometricEnabled && a.biometricAvailable;
  }

  @override
  void dispose() {
    for (final c in [proof, again, pin, repeat]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> pick() async {
    final a = context.read<AuthService>();
    try {
      final result = await BackupService().readBackupFile();
      if (result != null) {
        a.selectImport(result);
        if (mounted) {
          setState(() {
            backup = result;
            error = null;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              error = 'Cannot read this backup. Choose an intact .aegis file.',
        );
      }
    }
  }

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    final a = context.read<AuthService>();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      switch (mode) {
        case Mode.unlock:
          await a.unlock(access, proof.text);
        case Mode.create:
          await a.createVault(
            masterPassphrase: proof.text,
            pin: pin.text,
            enableBiometrics: device,
          );
        case Mode.change:
          await a.changeAccess(proof.text, access, pin.text, device);
          if (mounted) Navigator.pop(context, true);
        case Mode.verify:
          await a.verify(proof.text, access);
          if (mounted) Navigator.pop(context, true);
        case Mode.wipe:
          if (await confirm(
            context,
            'Erase this vault?',
            'All local versions and device access will be removed. An external backup and its recovery secret are needed to restore.',
            'Erase vault',
          )) {
            await a.wipeVault(proof.text, access);
          }
        case Mode.restore:
        case Mode.previous:
          if (a.isVaultCreated &&
              !await confirm(
                context,
                a.unreadable
                    ? 'Recover damaged vault?'
                    : 'Replace current vault?',
                a.unreadable
                    ? 'The original file will be kept separately. This backup becomes your active vault.'
                    : 'This replaces all records and local access. Export a backup first. Records are never merged.',
                'Replace vault',
              )) {
            return;
          }
          if (mode == Mode.restore && backup == null) {
            throw StateError('No file');
          }
          await a.restore(
            backup: mode == Mode.restore ? backup : null,
            proof: proof.text,
            access: access,
            newPin: pin.text,
            device: device,
          );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          error = a.waitSeconds > 0
              ? 'Too many attempts. Try again in ${a.waitSeconds} seconds.'
              : importing
              ? 'Restore failed. Check the selected version, recovery method and secret. Device verification must also finish.'
              : mode == Mode.create
              ? 'Could not create the vault. Check local storage and device verification.'
              : 'Could not verify access. Check your secret or use a recovery method. If the file is damaged, try the previous version.';
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AuthService>();
    final action = switch (mode) {
      Mode.unlock => 'Unlock',
      Mode.create => 'Create vault',
      Mode.change => 'Save access',
      Mode.wipe => 'Continue to erase',
      Mode.verify => 'Verify',
      _ => 'Restore vault',
    };
    return Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (mode == Mode.unlock) ...[
            const Text('VAULT LOCKED', style: eyebrow),
            const SizedBox(height: 10),
            const Text('Unlock Aegis Vault', style: heading),
            if (a.pendingImport != null && !a.unreadable)
              const Text(
                'After unlocking, continue your restore under Settings.',
              ),
            const SizedBox(height: 24),
          ],
          if (mode == Mode.restore) ...[
            OutlinedButton.icon(
              onPressed: busy ? null : pick,
              icon: const Icon(Icons.folder_open_outlined),
              label: Text(
                backup == null ? 'Choose .aegis file' : 'Choose another file',
              ),
            ),
            if (backup != null)
              Text('Backup selected · ${backup!.updatedIso.split("T").first}'),
            const SizedBox(height: 18),
          ],
          if (mode == Mode.previous)
            const Text(
              'Recover the last local copy using its master passphrase or emergency key. Recent changes may be missing.\n',
            ),
          if (mode == Mode.wipe)
            const Text(
              'Verify a recovery method before removing all local versions.\n',
            ),
          if (mode == Mode.change)
            const Text(
              'Verify your current access first. Your master passphrase and emergency key stay the same.\n',
            ),
          if (mode == Mode.create)
            const Text(
              'Choose a unique passphrase of at least 14 characters. There is no online reset.\n',
            ),
          if (mode != Mode.create)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: DropdownButtonFormField<Access>(
                isExpanded: true,
                initialValue: access,
                decoration: const InputDecoration(
                  labelText: 'Verification method',
                ),
                items: [
                  for (final v in Access.values)
                    if (v != Access.pin || !importing && mode != Mode.wipe)
                      DropdownMenuItem(
                        value: v,
                        child: Text(
                          v == Access.pin && a.biometricEnabled
                              ? 'Device + vault PIN'
                              : v.label,
                        ),
                      ),
                ],
                onChanged: busy
                    ? null
                    : (v) => setState(() {
                        access = v!;
                        proof.clear();
                        error = null;
                      }),
              ),
            ),
          Entry(
            proof,
            mode == Mode.change
                ? 'Current ${access.label.toLowerCase()}'
                : access.label,
            key: ValueKey(access),
            type: access == Access.pin ? TextInputType.number : null,
            private: true,
            onSubmit: setting ? null : submit,
            validate: (s) => s!.isEmpty
                ? 'Required'
                : mode == Mode.create && s.trim().length < 14
                ? 'Use at least 14 characters'
                : null,
          ),
          if (mode == Mode.create)
            Entry(
              again,
              'Repeat passphrase',
              private: true,
              validate: (s) => s == proof.text ? null : 'Passphrases differ',
            ),
          if (setting) ...[
            const Text('ON THIS DEVICE', style: eyebrow),
            const SizedBox(height: 14),
            Entry(
              pin,
              'New vault PIN',
              private: true,
              type: TextInputType.number,
              validate: (s) => RegExp(r'^\d{6,12}$').hasMatch(s!)
                  ? null
                  : 'Use 6 to 12 digits',
            ),
            Entry(
              repeat,
              'Repeat PIN',
              private: true,
              type: TextInputType.number,
              validate: (s) => s == pin.text ? null : 'PINs differ',
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: device,
              onChanged: !a.biometricAvailable || busy
                  ? null
                  : (v) => setState(() => device = v),
              title: Text(
                Platform.isWindows
                    ? 'Require Windows Hello'
                    : 'Require device verification',
              ),
              subtitle: Text(
                !a.biometricAvailable
                    ? 'Unavailable on this device'
                    : Platform.isAndroid
                    ? 'Keystore will ask twice during setup, to protect and verify the key.'
                    : 'An OS prompt before PIN unlock. The stored key is protected by your OS account.',
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (error != null)
            Semantics(
              liveRegion: true,
              child: Text('$error\n', style: const TextStyle(color: danger)),
            ),
          ActionButton(
            action,
            mode == Mode.restore && backup == null ? null : submit,
            busy: busy,
          ),
          if (mode == Mode.unlock) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: busy ? null : () => openAccess(context, Mode.previous),
              child: const Text('Recover previous version'),
            ),
            if (a.unreadable)
              TextButton(
                onPressed: busy
                    ? null
                    : () => openAccess(context, Mode.restore),
                child: const Text('Restore from encrypted backup'),
              ),
          ],
        ],
      ),
    );
  }
}
