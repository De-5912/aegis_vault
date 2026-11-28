import 'package:flutter/material.dart';
import '../../app/tokens.dart';
import '../../shared/widgets/obsidian_button.dart';
import '../../shared/widgets/obsidian_shield_header.dart';
import 'create_vault_screen.dart';
import 'restore_vault_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              const ObsidianShieldHeader(
                title: 'AEGIS VAULT',
                subtitle: 'Zero-Knowledge Cross-Platform Financial & Personal Vault',
                icon: Icons.shield,
              ),
              const SizedBox(height: 36),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: ObsidianTokens.midnight,
                  borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
                  border: Border.all(color: ObsidianTokens.slateBorder),
                ),
                child: const Column(
                  children: [
                    _FeatureRow(
                      icon: Icons.lock_outline,
                      title: 'AES-256-GCM & Argon2id',
                      subtitle: 'Authenticated envelope encryption with zero metadata exposure',
                    ),
                    SizedBox(height: 16),
                    _FeatureRow(
                      icon: Icons.cloud_off_rounded,
                      title: '100% Offline & Universal',
                      subtitle: 'Cross-platform manual backup (.aegis) for Android, Windows, and Linux',
                    ),
                    SizedBox(height: 16),
                    _FeatureRow(
                      icon: Icons.security,
                      title: '2-Stage Multifactor Auth',
                      subtitle: 'OS Trusted Device Auth + Independent Aegis Vault PIN',
                    ),
                  ],
                ),
              ),
              const Spacer(),
              ObsidianButton(
                label: 'Create New Encrypted Vault',
                icon: Icons.add_moderator_outlined,
                style: ObsidianButtonStyle.primary,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CreateVaultScreen()),
                  );
                },
              ),
              const SizedBox(height: 12),
              ObsidianButton(
                label: 'Restore Existing Vault (.aegis)',
                icon: Icons.restore_outlined,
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
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: ObsidianTokens.imperialViolet, size: 24),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: ObsidianTokens.platinum,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: ObsidianTokens.mutedSilver,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
