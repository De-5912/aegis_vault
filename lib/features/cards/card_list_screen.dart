import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/tokens.dart';
import '../../core/security/auth_service.dart';
import '../../shared/models/card_item.dart';
import '../../shared/widgets/obsidian_master_detail.dart';
import '../../shared/widgets/obsidian_card_preview.dart';
import 'card_detail_screen.dart';

class CardListScreen extends StatefulWidget {
  final String categoryFilter;

  const CardListScreen({super.key, this.categoryFilter = 'All'});

  @override
  State<CardListScreen> createState() => _CardListScreenState();
}

class _CardListScreenState extends State<CardListScreen> {
  final Set<String> _unmaskedCardIds = {};

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final cards = authService.vaultData?.cards ?? [];

    final filtered = cards.where((c) {
      if (widget.categoryFilter.toLowerCase() == 'all') return true;
      return c.cardCategory.toLowerCase() == widget.categoryFilter.toLowerCase();
    }).toList();

    return ObsidianMasterDetail<CardItem>(
      title: 'Payment Cards Vault',
      items: filtered,
      emptyText: 'No payment cards found for filter',
      emptyIcon: Icons.credit_card_off_outlined,
      itemListTile: (context, card, isSelected) {
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected ? ObsidianTokens.royalViolet.withValues(alpha: 0.15) : ObsidianTokens.midnight,
            borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
            border: Border.all(
              color: isSelected ? ObsidianTokens.royalViolet : ObsidianTokens.slateBorder,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: ObsidianTokens.royalViolet.withValues(alpha: 0.2),
                child: const Icon(Icons.credit_card, color: ObsidianTokens.royalViolet, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.bankName,
                      style: const TextStyle(fontWeight: FontWeight.w800, color: ObsidianTokens.platinum, fontSize: 14),
                    ),
                    Text(
                      '${card.cardNickname} (${card.cardCategory})',
                      style: const TextStyle(color: ObsidianTokens.mutedSilver, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Text(
                card.cardNetwork.toUpperCase(),
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: ObsidianTokens.royalViolet),
              ),
            ],
          ),
        );
      },
      detailBuilder: (context, card) {
        if (card == null) return const SizedBox.shrink();
        final isUnmasked = _unmaskedCardIds.contains(card.id);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ObsidianCardPreview(
              card: card,
              isUnmasked: isUnmasked,
              preset: CardThemePreset.obsidian,
              onToggleMask: () {
                setState(() {
                  if (isUnmasked) {
                    _unmaskedCardIds.remove(card.id);
                  } else {
                    _unmaskedCardIds.add(card.id);
                  }
                });
              },
              onEdit: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => CardDetailScreen(cardItem: card)),
                );
              },
            ),
            if (card.notes.isNotEmpty) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: ObsidianTokens.midnight,
                  borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
                  border: Border.all(color: ObsidianTokens.slateBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('CARD NOTES', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: ObsidianTokens.royalViolet, letterSpacing: 1.2)),
                    const SizedBox(height: 8),
                    Text(card.notes, style: const TextStyle(fontSize: 14, color: ObsidianTokens.platinum)),
                  ],
                ),
              ),
            ],
          ],
        );
      },
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CardDetailScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Payment Card'),
        backgroundColor: ObsidianTokens.royalViolet,
      ),
    );
  }
}
