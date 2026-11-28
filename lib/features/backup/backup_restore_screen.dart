import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/tokens.dart';
import '../../core/security/auth_service.dart';
import '../../shared/widgets/obsidian_button.dart';
import '../onboarding/restore_vault_screen.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  bool _isExporting = false;

  Future<void> _exportBackup() async {
    setState(() {
      _isExporting = true;
    });

    try {
      final authService = context.read<AuthService>();
      final path = await authService.exportBackup();
      if (mounted) {
        setState(() {
          _isExporting = false;
        });
        if (path != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Encrypted backup successfully exported to:\n$path')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isExporting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup & Recovery'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                color: ObsidianTokens.midnight,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: ObsidianTokens.imperialViolet.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.download_outlined, color: ObsidianTokens.imperialViolet),
                          ),
                          const SizedBox(width: 12),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Export Encrypted Backup',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ObsidianTokens.platinum),
                              ),
                              Text(
                                'Creates a portable .aegis backup file',
                                style: TextStyle(fontSize: 12, color: ObsidianTokens.mutedSilver),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Your backup file is encrypted with your Master Passphrase and Emergency Recovery Key using AES-256-GCM. It contains no hardware-backed key dependencies and can be restored across Android, Windows, or Linux.',
                        style: TextStyle(fontSize: 13, height: 1.4, color: ObsidianTokens.platinum),
                      ),
                      const SizedBox(height: 20),
                      ObsidianButton(
                        label: 'Export .aegis Backup File',
                        icon: Icons.file_download_outlined,
                        isLoading: _isExporting,
                        onPressed: _exportBackup,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Card(
                color: ObsidianTokens.midnight,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: ObsidianTokens.amberWarning.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.upload_outlined, color: ObsidianTokens.amberWarning),
                          ),
                          const SizedBox(width: 12),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Restore from Backup',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ObsidianTokens.platinum),
                              ),
                              Text(
                                'Import existing .aegis backup file',
                                style: TextStyle(fontSize: 12, color: ObsidianTokens.mutedSilver),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Import an encrypted backup file from another device or prior installation. You must provide your Master Passphrase or Emergency Recovery Key.',
                        style: TextStyle(fontSize: 13, height: 1.4, color: ObsidianTokens.platinum),
                      ),
                      const SizedBox(height: 20),
                      ObsidianButton(
                        label: 'Restore Encrypted Backup',
                        icon: Icons.restore,
                        style: ObsidianButtonStyle.secondary,
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const RestoreVaultScreen()),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
