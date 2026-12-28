import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/security/auth_service.dart';
import '../../shared/widgets/common.dart';
import '../access.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final minutes = auth.lockTimeoutMinutes;
    Widget group(String name) => Padding(
      padding: const EdgeInsets.fromLTRB(14, 22, 0, 8),
      child: Text(name, style: eyebrow),
    );
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 32),
          children: [
            group('ACCESS'),
            if (auth.cleanupWarning)
              const Text(
                'Previous device credentials may still exist. Avoid relying on the change until you have verified local storage.',
                style: TextStyle(color: danger),
              ),
            ListTile(
              leading: const Icon(Icons.pin_outlined),
              title: const Text('PIN and device verification'),
              subtitle: Text(
                auth.legacy
                    ? 'Legacy access · Set a new PIN to migrate'
                    : auth.biometricEnabled
                    ? 'Device verification and vault PIN'
                    : 'Vault PIN only',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openAccess(context, Mode.change),
            ),
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: const Text('Auto-lock'),
              subtitle: Text('After $minutes min of inactivity or when hidden'),
              onTap: () async {
                final result = await showDialog<int>(
                  context: context,
                  builder: (ctx) => SimpleDialog(
                    title: const Text('Lock after inactivity'),
                    children: [
                      for (final n in [1, 2, 5, 10, 15, 30])
                        SimpleDialogOption(
                          onPressed: () => Navigator.pop(ctx, n),
                          child: Text('$n min'),
                        ),
                    ],
                  ),
                );
                if (result != null && context.mounted) {
                  try {
                    await auth.setLockTimeoutMinutes(result);
                  } catch (_) {
                    if (context.mounted) {
                      message(context, 'Could not save timeout.');
                    }
                  }
                }
              },
            ),
            const Divider(),
            group('BACKUP & RECOVERY'),
            ListTile(
              leading: const Icon(Icons.save_alt),
              title: const Text('Export encrypted backup'),
              subtitle: const Text('Save an .aegis file to local storage.'),
              onTap: () async {
                try {
                  final result = await auth.exportBackup();
                  if (result != null && context.mounted) {
                    message(context, 'Backup exported');
                  }
                } catch (_) {
                  if (context.mounted) {
                    message(context, 'Export failed. Check the destination.');
                  }
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.restore),
              title: Text(
                auth.pendingImport == null
                    ? 'Restore backup'
                    : 'Continue restore',
              ),
              subtitle: const Text(
                'Replaces this vault after verification. Picking a file may lock the vault. Unlock and return here to continue.',
              ),
              onTap: () => openAccess(context, Mode.restore),
            ),
            ListTile(
              leading: const Icon(Icons.key_outlined),
              title: const Text('Emergency key'),
              subtitle: Text(
                auth.hasRecovery
                    ? 'Configured. Only shown at creation. Keep it apart from your backup.'
                    : 'Not configured. Keep your master passphrase safe.',
              ),
            ),
            const Divider(),
            group('LOCAL DATA'),
            ListTile(
              leading: const Icon(Icons.delete_forever_outlined, color: danger),
              title: const Text('Erase vault', style: TextStyle(color: danger)),
              onTap: () => openAccess(context, Mode.wipe),
            ),
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'No account or sync. Clipboard history and other apps may retain copies. Auto-clear is best effort.',
                style: caption,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
