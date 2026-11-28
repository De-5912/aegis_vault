import 'package:flutter/material.dart';
import '../../app/tokens.dart';
import 'aegis_card.dart';

class SecurityStatusCard extends StatelessWidget {
  final int totalItems;
  final bool isUnlocked;
  final bool biometricsEnabled;
  final VoidCallback? onLockTap;

  const SecurityStatusCard({
    super.key,
    required this.totalItems,
    required this.isUnlocked,
    required this.biometricsEnabled,
    this.onLockTap,
  });

  @override
  Widget build(BuildContext context) {
    return AegisCard(
      color: ObsidianTokens.midnight,
      border: Border.all(
        color: ObsidianTokens.imperialViolet.withValues(alpha: 0.4),
        width: 1.5,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ObsidianTokens.emeraldSuccess.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: ObsidianTokens.emeraldSuccess.withValues(alpha: 0.4)),
                    ),
                    child: const Icon(
                      Icons.shield_outlined,
                      color: ObsidianTokens.emeraldSuccess,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Obsidian Vault Shield Active',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: ObsidianTokens.platinum,
                        ),
                      ),
                      Text(
                        'AES-256-GCM • Argon2id • 2-Stage MFA',
                        style: TextStyle(
                          fontSize: 12,
                          color: ObsidianTokens.mutedSilver.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (onLockTap != null)
                IconButton(
                  onPressed: onLockTap,
                  icon: const Icon(Icons.lock_clock_outlined, color: ObsidianTokens.amberWarning),
                  tooltip: 'Lock Vault Now',
                ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, color: ObsidianTokens.slateBorder),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem('Encrypted Items', '$totalItems', Icons.folder_outlined),
              _buildStatItem('2-Stage MFA', biometricsEnabled ? 'Enabled' : 'PIN Only', Icons.security),
              _buildStatItem('Storage', '100% Offline', Icons.cloud_off_outlined),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 22, color: ObsidianTokens.imperialViolet),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: ObsidianTokens.platinum,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: ObsidianTokens.mutedSilver,
          ),
        ),
      ],
    );
  }
}
