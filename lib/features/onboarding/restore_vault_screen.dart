import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/tokens.dart';
import '../../core/crypto/vault_envelope.dart';
import '../../core/storage/backup_service.dart';
import '../../core/security/auth_service.dart';
import '../../shared/widgets/aegis_text_field.dart';
import '../../shared/widgets/obsidian_button.dart';

class RestoreVaultScreen extends StatefulWidget {
  const RestoreVaultScreen({super.key});

  @override
  State<RestoreVaultScreen> createState() => _RestoreVaultScreenState();
}

class _RestoreVaultScreenState extends State<RestoreVaultScreen> {
  final _backupService = BackupService();
  final _keyController = TextEditingController();
  final _newPinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  VaultEnvelope? _selectedEnvelope;
  bool _enableBiometrics = true;
  bool _isLoading = false;

  Future<void> _pickBackupFile() async {
    try {
      final envelope = await _backupService.readBackupFile();
      if (envelope != null) {
        setState(() {
          _selectedEnvelope = envelope;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invalid backup file: $e')),
        );
      }
    }
  }

  Future<void> _restore() async {
    if (_selectedEnvelope == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an encrypted backup file first')),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final authService = context.read<AuthService>();
      await authService.restoreVaultFromBackup(
        backupEnvelope: _selectedEnvelope!,
        passphraseOrRecoveryKey: _keyController.text,
        newPin: _newPinController.text,
        enableBiometrics: _enableBiometrics,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vault successfully restored!')),
        );
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restoration failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Restore Encrypted Vault'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.restore_page_outlined,
                  size: 48,
                  color: ObsidianTokens.imperialViolet,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Import Aegis Vault Backup',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: ObsidianTokens.platinum,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Select an encrypted .aegis backup file and provide your Master Passphrase or Recovery Key.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: ObsidianTokens.mutedSilver,
                  ),
                ),
                const SizedBox(height: 24),
                ObsidianButton(
                  label: _selectedEnvelope == null ? 'Select .aegis Backup File' : 'Backup Selected (v${_selectedEnvelope!.version})',
                  icon: Icons.file_open_outlined,
                  style: ObsidianButtonStyle.secondary,
                  onPressed: _pickBackupFile,
                ),
                const SizedBox(height: 24),
                if (_selectedEnvelope != null) ...[
                  AegisTextField(
                    controller: _keyController,
                    label: 'Master Passphrase or Emergency Recovery Key',
                    hint: 'Original passphrase or 64-char key',
                    isPassword: true,
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Required to decrypt backup';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  AegisTextField(
                    controller: _newPinController,
                    label: 'New Local PIN for this device',
                    hint: '4 - 8 digits',
                    isPassword: true,
                    keyboardType: TextInputType.number,
                    validator: (val) {
                      if (val == null || val.length < 4 || val.length > 8 || int.tryParse(val) == null) {
                        return 'PIN must be 4 to 8 digits';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  AegisTextField(
                    controller: _confirmPinController,
                    label: 'Confirm New PIN',
                    hint: 'Re-enter PIN',
                    isPassword: true,
                    keyboardType: TextInputType.number,
                    validator: (val) {
                      if (val != _newPinController.text) {
                        return 'PINs do not match';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    value: _enableBiometrics,
                    onChanged: (val) {
                      setState(() {
                        _enableBiometrics = val;
                      });
                    },
                    title: const Text('Enable Stage 1 Device Auth on this device', style: TextStyle(color: ObsidianTokens.platinum, fontWeight: FontWeight.w700)),
                    activeThumbColor: ObsidianTokens.imperialViolet,
                    contentPadding: EdgeInsets.zero,
                  ),
                  const SizedBox(height: 32),
                  ObsidianButton(
                    label: 'Decrypt & Restore Vault',
                    icon: Icons.lock_open,
                    isLoading: _isLoading,
                    onPressed: _restore,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
