import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/tokens.dart';
import '../../core/security/auth_service.dart';
import '../../core/utilities/clipboard_service.dart';
import '../../shared/models/credential_item.dart';
import '../../shared/widgets/obsidian_master_detail.dart';
import 'credential_detail_screen.dart';

class PasswordListScreen extends StatefulWidget {
  final String categoryFilter;

  const PasswordListScreen({super.key, this.categoryFilter = 'All'});

  @override
  State<PasswordListScreen> createState() => _PasswordListScreenState();
}

class _PasswordListScreenState extends State<PasswordListScreen> {
  String _searchQuery = '';
  late String _selectedCategory;
  final Set<String> _unmaskedPasswordIds = {}; // State tracking for password visibility (Task 2)

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.categoryFilter;
  }

  @override
  void didUpdateWidget(covariant PasswordListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.categoryFilter != oldWidget.categoryFilter) {
      _selectedCategory = widget.categoryFilter;
    }
  }

  bool _matchesCategory(CredentialItem item, String filter) {
    final f = filter.trim().toLowerCase();
    if (f == 'all' || f == 'all credentials') return true;
    final cat = CredentialItem.normalizeCategory(item.category).toLowerCase();
    return cat == f;
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final credentials = authService.vaultData?.credentials ?? [];

    final filtered = credentials.where((c) {
      final matchesSearch = _searchQuery.isEmpty ||
          c.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.username.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.website.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesCat = _matchesCategory(c, _selectedCategory);
      return matchesSearch && matchesCat;
    }).toList();

    return ObsidianMasterDetail<CredentialItem>(
      title: 'Credentials Vault',
      items: filtered,
      emptyText: 'No credentials found for category "$_selectedCategory"',
      emptyIcon: Icons.vpn_key_off_outlined,
      filterHeader: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            TextField(
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
              decoration: const InputDecoration(
                hintText: 'Search website, username...',
                prefixIcon: Icon(Icons.search, color: ObsidianTokens.mutedSilver),
              ),
            ),
          ],
        ),
      ),
      itemListTile: (context, item, isSelected) {
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected ? ObsidianTokens.imperialViolet.withValues(alpha: 0.15) : ObsidianTokens.midnight,
            borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
            border: Border.all(
              color: isSelected ? ObsidianTokens.imperialViolet : ObsidianTokens.slateBorder,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: ObsidianTokens.imperialViolet.withValues(alpha: 0.2),
                child: const Icon(Icons.vpn_key_outlined, color: ObsidianTokens.imperialViolet, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(fontWeight: FontWeight.w800, color: ObsidianTokens.platinum, fontSize: 14),
                    ),
                    Text(
                      '${item.username.isNotEmpty ? item.username : item.website} • ${item.category}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: ObsidianTokens.mutedSilver, fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.copy_outlined, size: 18, color: ObsidianTokens.mutedSilver),
                tooltip: 'Copy Password',
                onPressed: () {
                  ClipboardService.copyWithAutoClear(
                    item.password,
                    onCleared: () {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Password cleared from clipboard')),
                        );
                      }
                    },
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Password copied (clears in 30s)')),
                  );
                },
              ),
            ],
          ),
        );
      },
      detailBuilder: (context, selectedItem) {
        if (selectedItem == null) {
           _unmaskedPasswordIds.clear(); // Clear memory state when unselected
           return const SizedBox.shrink();
        }
        return _buildCredentialDetailWorkspace(context, selectedItem);
      },
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const CredentialDetailScreen(),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Credential'),
        backgroundColor: ObsidianTokens.imperialViolet,
      ),
    );
  }

  Widget _buildCredentialDetailWorkspace(BuildContext context, CredentialItem credential) {
    final isPasswordUnmasked = _unmaskedPasswordIds.contains(credential.id);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: ObsidianTokens.imperialViolet.withValues(alpha: 0.2),
              child: const Icon(Icons.vpn_key_outlined, color: ObsidianTokens.imperialViolet, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    credential.title,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: ObsidianTokens.platinum),
                  ),
                  Text(
                    'Category: ${credential.category}',
                    style: const TextStyle(fontSize: 13, color: ObsidianTokens.mutedSilver),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: ObsidianTokens.imperialViolet),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => CredentialDetailScreen(credential: credential)),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Divider(color: ObsidianTokens.slateBorder),
        const SizedBox(height: 16),

        _buildDetailFieldRow(context, 'USERNAME / EMAIL', credential.username, allowCopy: true),
        const SizedBox(height: 16),
        _buildDetailFieldRow(
          context, 
          'PASSWORD', 
          isPasswordUnmasked ? credential.password : '••••••••••••••••', 
          isPassword: true, 
          allowCopy: true,
          copyValue: credential.password,
          onToggleMask: () {
            setState(() {
              if (isPasswordUnmasked) {
                _unmaskedPasswordIds.remove(credential.id);
              } else {
                _unmaskedPasswordIds.add(credential.id);
              }
            });
          },
          isMasked: !isPasswordUnmasked,
        ),
        if (credential.website.isNotEmpty) ...[
          const SizedBox(height: 16),
          _buildDetailFieldRow(context, 'WEBSITE / APP URL', credential.website, allowCopy: true),
        ],
        if (credential.notes.isNotEmpty) ...[
          const SizedBox(height: 16),
          _buildDetailFieldRow(context, 'SECURE NOTES', credential.notes),
        ],
      ],
    );
  }

  Widget _buildDetailFieldRow(BuildContext context, String label, String value, {bool isPassword = false, bool allowCopy = false, String? copyValue, VoidCallback? onToggleMask, bool isMasked = false}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ObsidianTokens.midnight,
        borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
        border: Border.all(color: ObsidianTokens.slateBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: ObsidianTokens.mutedSilver, letterSpacing: 1.0)),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ObsidianTokens.platinum, fontFamily: 'monospace'),
                ),
              ),
              Row(
                children: [
                  if (onToggleMask != null)
                    IconButton(
                      icon: Icon(isMasked ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 18, color: ObsidianTokens.mutedSilver),
                      onPressed: onToggleMask,
                    ),
                  if (allowCopy)
                    IconButton(
                      icon: const Icon(Icons.copy_outlined, size: 18, color: ObsidianTokens.imperialViolet),
                      onPressed: () {
                        ClipboardService.copyWithAutoClear(copyValue ?? value);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Copied to clipboard (clears in 30s)')),
                        );
                      },
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
