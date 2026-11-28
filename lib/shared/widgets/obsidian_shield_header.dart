import 'package:flutter/material.dart';
import '../../app/tokens.dart';

class ObsidianShieldHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const ObsidianShieldHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon = Icons.shield_outlined,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Center(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      ObsidianTokens.imperialViolet.withValues(alpha: 0.25),
                      ObsidianTokens.royalViolet.withValues(alpha: 0.05),
                      Colors.transparent,
                    ],
                    stops: const [0.3, 0.7, 1.0],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: ObsidianTokens.graphite,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: ObsidianTokens.imperialViolet.withValues(alpha: 0.5),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: ObsidianTokens.imperialViolet.withValues(alpha: 0.2),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  icon,
                  size: 44,
                  color: ObsidianTokens.imperialViolet,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.0,
            color: ObsidianTokens.platinum,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            color: ObsidianTokens.mutedSilver,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}
