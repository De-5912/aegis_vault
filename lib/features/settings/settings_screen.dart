import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/tokens.dart';
import '../../core/security/auth_service.dart';
import '../../shared/widgets/aegis_text_field.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _passphraseController = TextEditingController();
  final _pinController = TextEditingController();

  Future<void> _viewRecoveryKey() async {
    _passphraseController.clear();

    final verified = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: ObsidianTokens.midnight,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
            side: const BorderSide(color: ObsidianTokens.slateBorder),
          ),
          title: const Text('Security Verification', style: TextStyle(color: ObsidianTokens.platinum, fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Enter your Master Passphrase to reveal Emergency Recovery Key:', style: TextStyle(color: ObsidianTokens.mutedSilver, fontSize: 13)),
              const SizedBox(height: 16),
              AegisTextField(
                controller: _passphraseController,
                label: 'Master Passphrase',
                isPassword: true,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel', style: TextStyle(color: ObsidianTokens.mutedSilver)),
            ),
            ElevatedButton(
              onPressed: () async {
                final authService = context.read<AuthService>();
                try {
                  final valid = await authService.unlockWithMasterPassphrase(_passphraseController.text);
                  if (dialogContext.mounted) Navigator.pop(dialogContext, valid);
                } catch (_) {
                  if (dialogContext.mounted) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      const SnackBar(content: Text('Incorrect Master Passphrase')),
                    );
                  }
                }
              },
              child: const Text('Verify'),
            ),
          ],
        );
      },
    );

    _passphraseController.clear(); // Sanitize

    if (verified == true && mounted) {
      final authService = context.read<AuthService>();
      final key = authService.currentEnvelope?.wrappedVekRecovery != null
          ? 'EMERGENCY RECOVERY KEY ACTIVE'
          : 'NO RECOVERY KEY AVAILABLE';

      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: ObsidianTokens.midnight,
          title: const Text('Emergency Recovery Key', style: TextStyle(color: ObsidianTokens.platinum, fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Your recovery key protects cross-device restore capability:', style: TextStyle(color: ObsidianTokens.mutedSilver, fontSize: 13)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: ObsidianTokens.obsidian,
                  borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
                  border: Border.all(color: ObsidianTokens.emeraldSuccess),
                ),
                child: SelectableText(
                  key,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w800,
                    color: ObsidianTokens.emeraldSuccess,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _toggleBiometrics(bool newValue) async {
    _pinController.clear();
    final authService = context.read<AuthService>();

    final verified = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: ObsidianTokens.midnight,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
            side: const BorderSide(color: ObsidianTokens.slateBorder),
          ),
          title: const Text('Security Verification', style: TextStyle(color: ObsidianTokens.platinum, fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                newValue ? 'Enter your PIN to enable biometrics:' : 'Enter your PIN to disable biometrics and rely only on PIN:',
                style: const TextStyle(color: ObsidianTokens.mutedSilver, fontSize: 13),
              ),
              const SizedBox(height: 16),
              AegisTextField(
                controller: _pinController,
                label: 'Aegis PIN',
                isPassword: true,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel', style: TextStyle(color: ObsidianTokens.mutedSilver)),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  // Verify PIN and apply setting in one step using the new method
                  await authService.setBiometricsEnabled(newValue, _pinController.text);
                  if (dialogContext.mounted) Navigator.pop(dialogContext, true);
                } catch (e) {
                  if (dialogContext.mounted) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
                    );
                  }
                }
              },
              child: const Text('Verify & Save'),
            ),
          ],
        );
      },
    );

    _pinController.clear(); // Sanitize
    if (verified == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(newValue ? 'Biometrics enabled securely' : 'Biometrics disabled securely')),
      );
    }
  }

  Future<void> _wipeVault() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: ObsidianTokens.midnight,
        title: const Text('WIPE ENTIRE VAULT', style: TextStyle(color: ObsidianTokens.crimsonError, fontWeight: FontWeight.w800)),
        content: const Text(
          'Warning: This action will permanently erase all encrypted data, local keys, and settings from this device. THIS CANNOT BE UNDONE.',
          style: TextStyle(color: ObsidianTokens.mutedSilver, fontSize: 13),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel', style: TextStyle(color: ObsidianTokens.mutedSilver))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: ObsidianTokens.crimsonError),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Permanently Erase Vault'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final authService = context.read<AuthService>();
    await authService.wipeVault();

    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Security & Vault Settings'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Multifactor Authentication',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ObsidianTokens.imperialViolet),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Enable Stage 1 Device Auth', style: TextStyle(fontWeight: FontWeight.w700, color: ObsidianTokens.platinum)),
              subtitle: const Text('Windows Hello / Fingerprint / Biometrics'),
              value: authService.biometricEnabled,
              activeThumbColor: ObsidianTokens.imperialViolet,
              onChanged: (val) {
                _toggleBiometrics(val);
              },
            ),
            const Divider(color: ObsidianTokens.slateBorder),
            ListTile(
              title: const Text('Auto-Lock Timeout', style: TextStyle(fontWeight: FontWeight.w700, color: ObsidianTokens.platinum)),
              subtitle: Text('Lock after ${authService.lockTimeoutMinutes} minutes of inactivity', style: const TextStyle(color: ObsidianTokens.mutedSilver)),
              trailing: DropdownButton<int>(
                value: authService.lockTimeoutMinutes,
                dropdownColor: ObsidianTokens.midnight,
                items: const [
                  DropdownMenuItem(value: 1, child: Text('1 min')),
                  DropdownMenuItem(value: 5, child: Text('5 min')),
                  DropdownMenuItem(value: 15, child: Text('15 min')),
                  DropdownMenuItem(value: 30, child: Text('30 min')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    authService.setLockTimeoutMinutes(val);
                  }
                },
              ),
            ),
            const Divider(color: ObsidianTokens.slateBorder),
            ListTile(
              leading: const Icon(Icons.key_outlined, color: ObsidianTokens.emeraldSuccess),
              title: const Text('Emergency Recovery Key', style: TextStyle(fontWeight: FontWeight.w700, color: ObsidianTokens.platinum)),
              subtitle: const Text('Verify Master Passphrase to view recovery key', style: TextStyle(color: ObsidianTokens.mutedSilver)),
              trailing: const Icon(Icons.chevron_right, color: ObsidianTokens.mutedSilver),
              onTap: _viewRecoveryKey,
            ),
            const SizedBox(height: 32),
            const Text(
              'Danger Zone',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ObsidianTokens.crimsonError),
            ),
            const SizedBox(height: 12),
            Card(
              color: ObsidianTokens.crimsonError.withValues(alpha: 0.1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
                side: const BorderSide(color: ObsidianTokens.crimsonError, width: 1),
              ),
              child: ListTile(
                leading: const Icon(Icons.delete_forever_outlined, color: ObsidianTokens.crimsonError),
                title: const Text(
                  'Wipe Encrypted Vault',
                  style: TextStyle(color: ObsidianTokens.crimsonError, fontWeight: FontWeight.w800),
                ),
                subtitle: const Text('Permanently delete all local data and credentials', style: TextStyle(color: ObsidianTokens.mutedSilver)),
                onTap: _wipeVault,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
