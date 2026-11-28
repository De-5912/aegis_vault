import 'package:flutter/material.dart';
import '../../app/tokens.dart';
import '../models/card_item.dart';

enum CardThemePreset { obsidian, royalViolet, antiqueGold, midnight }

class ObsidianCardPreview extends StatelessWidget {
  final CardItem card;
  final bool isUnmasked;
  final VoidCallback? onToggleMask;
  final VoidCallback? onEdit;
  final CardThemePreset preset;

  const ObsidianCardPreview({
    super.key,
    required this.card,
    this.isUnmasked = false,
    this.onToggleMask,
    this.onEdit,
    this.preset = CardThemePreset.obsidian,
  });

  LinearGradient _getGradient() {
    switch (preset) {
      case CardThemePreset.obsidian:
        return const LinearGradient(
          colors: [Color(0xFF1E2330), Color(0xFF0F1219)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case CardThemePreset.royalViolet:
        return const LinearGradient(
          colors: [Color(0xFF6D28D9), Color(0xFF3B0764)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case CardThemePreset.antiqueGold:
        return const LinearGradient(
          colors: [Color(0xFF3A2E1A), Color(0xFF1F180C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case CardThemePreset.midnight:
        return const LinearGradient(
          colors: [Color(0xFF1A233A), Color(0xFF0A0F1D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    }
  }

  Color _getBorderColor() {
    switch (preset) {
      case CardThemePreset.antiqueGold:
        return ObsidianTokens.antiqueGold.withValues(alpha: 0.6);
      case CardThemePreset.royalViolet:
        return ObsidianTokens.imperialViolet.withValues(alpha: 0.6);
      default:
        return ObsidianTokens.slateBorder;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: _getGradient(),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _getBorderColor(), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    card.bankName.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      color: ObsidianTokens.antiqueGold,
                    ),
                  ),
                  Text(
                    '${card.cardNickname} • ${card.cardCategory}',
                    style: const TextStyle(fontSize: 12, color: ObsidianTokens.mutedSilver),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: ObsidianTokens.imperialViolet.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: ObsidianTokens.imperialViolet.withValues(alpha: 0.5)),
                ),
                child: Text(
                  card.cardNetwork.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: ObsidianTokens.platinum,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isUnmasked ? card.cardNumber : card.maskedCardNumber,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2.5,
                  fontFamily: 'monospace',
                  color: ObsidianTokens.platinum,
                ),
              ),
              if (onToggleMask != null)
                IconButton(
                  icon: Icon(
                    isUnmasked ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: ObsidianTokens.mutedSilver,
                    size: 20,
                  ),
                  onPressed: onToggleMask,
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CARDHOLDER',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: ObsidianTokens.mutedSilver, letterSpacing: 1.0),
                  ),
                  Text(
                    card.cardholderName.toUpperCase(),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ObsidianTokens.platinum),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'EXPIRES',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: ObsidianTokens.mutedSilver, letterSpacing: 1.0),
                  ),
                  Text(
                    '${card.expirationMonth}/${card.expirationYear}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ObsidianTokens.platinum),
                  ),
                ],
              ),
              if (onEdit != null)
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: ObsidianTokens.imperialViolet, size: 20),
                  onPressed: onEdit,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
