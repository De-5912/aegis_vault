import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/tokens.dart';
import '../../core/security/auth_service.dart';
import '../../core/utilities/clipboard_service.dart';
import '../../shared/models/secure_note_item.dart';
import '../../shared/widgets/obsidian_master_detail.dart';
import 'note_detail_screen.dart';

class NoteListScreen extends StatefulWidget {
  const NoteListScreen({super.key});

  @override
  State<NoteListScreen> createState() => _NoteListScreenState();
}

class _NoteListScreenState extends State<NoteListScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final notes = authService.vaultData?.notes ?? [];

    final filtered = notes.where((n) {
      return n.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          n.content.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          n.category.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return ObsidianMasterDetail<SecureNoteItem>(
      title: 'Secure Encrypted Notes',
      items: filtered,
      emptyText: 'No secure notes found',
      emptyIcon: Icons.note_alt_outlined,
      filterHeader: Padding(
        padding: const EdgeInsets.all(12.0),
        child: TextField(
          onChanged: (val) {
            setState(() {
              _searchQuery = val;
            });
          },
          decoration: const InputDecoration(
            hintText: 'Search notes...',
            prefixIcon: Icon(Icons.search, color: ObsidianTokens.mutedSilver),
          ),
        ),
      ),
      itemListTile: (context, note, isSelected) {
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected ? ObsidianTokens.antiqueGold.withValues(alpha: 0.15) : ObsidianTokens.midnight,
            borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
            border: Border.all(
              color: isSelected ? ObsidianTokens.antiqueGold : ObsidianTokens.slateBorder,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: ObsidianTokens.antiqueGold.withValues(alpha: 0.2),
                child: const Icon(Icons.note_alt_outlined, color: ObsidianTokens.antiqueGold, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note.title,
                      style: const TextStyle(fontWeight: FontWeight.w800, color: ObsidianTokens.platinum, fontSize: 14),
                    ),
                    Text(
                      note.content,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: ObsidianTokens.mutedSilver, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
      detailBuilder: (context, note) {
        if (note == null) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: ObsidianTokens.antiqueGold.withValues(alpha: 0.2),
                  child: const Icon(Icons.note_alt_outlined, color: ObsidianTokens.antiqueGold, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        note.title,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: ObsidianTokens.platinum),
                      ),
                      Text(
                        'Category: ${note.category}',
                        style: const TextStyle(fontSize: 13, color: ObsidianTokens.mutedSilver),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: ObsidianTokens.antiqueGold),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => NoteDetailScreen(noteItem: note)),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Divider(color: ObsidianTokens.slateBorder),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: ObsidianTokens.midnight,
                borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
                border: Border.all(color: ObsidianTokens.slateBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'ENCRYPTED NOTE CONTENT',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: ObsidianTokens.antiqueGold, letterSpacing: 1.2),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy_outlined, size: 18, color: ObsidianTokens.antiqueGold),
                        onPressed: () {
                          ClipboardService.copyWithAutoClear(note.content);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Note copied to clipboard (clears in 30s)')),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SelectableText(
                    note.content,
                    style: const TextStyle(fontSize: 15, color: ObsidianTokens.platinum, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        );
      },
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NoteDetailScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Note'),
        backgroundColor: ObsidianTokens.antiqueGold,
      ),
    );
  }
}
