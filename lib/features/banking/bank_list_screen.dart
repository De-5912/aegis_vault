import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/tokens.dart';
import '../../core/security/auth_service.dart';
import '../../core/utilities/clipboard_service.dart';
import '../../shared/models/bank_account_item.dart';
import '../../shared/widgets/obsidian_master_detail.dart';
import 'bank_detail_screen.dart';

class BankListScreen extends StatefulWidget {
  final String categoryFilter;

  const BankListScreen({super.key, this.categoryFilter = 'All'});

  @override
  State<BankListScreen> createState() => _BankListScreenState();
}

class _BankListScreenState extends State<BankListScreen> {
  final Set<String> _unmaskedAccountIds = {};
  final Set<String> _unmaskedPasswordIds = {};

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final accounts = authService.vaultData?.bankAccounts ?? [];

    final filtered = accounts.where((b) {
      if (widget.categoryFilter.toLowerCase() == 'all') return true;
      return b.accountType.toLowerCase() == widget.categoryFilter.toLowerCase();
    }).toList();

    return ObsidianMasterDetail<BankAccountItem>(
      title: 'Bank Accounts Vault',
      items: filtered,
      emptyText: 'No bank accounts found for filter',
      emptyIcon: Icons.account_balance_outlined,
      itemListTile: (context, bank, isSelected) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected ? ObsidianTokens.emeraldSuccess.withValues(alpha: 0.15) : ObsidianTokens.midnight,
            borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
            border: Border.all(
              color: isSelected ? ObsidianTokens.emeraldSuccess : ObsidianTokens.slateBorder,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: ObsidianTokens.emeraldSuccess.withValues(alpha: 0.2),
                    child: const Icon(Icons.account_balance, color: ObsidianTokens.emeraldSuccess, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bank.bankName,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ObsidianTokens.platinum),
                        ),
                        Text(
                          '${bank.accountHolderName} • ${bank.accountType}',
                          style: const TextStyle(fontSize: 12, color: ObsidianTokens.mutedSilver),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                bank.maskedAccountNumber,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, fontFamily: 'monospace', color: ObsidianTokens.platinum),
              ),
            ],
          ),
        );
      },
      detailBuilder: (context, bank) {
        if (bank == null) return const SizedBox.shrink();
        final isAccountUnmasked = _unmaskedAccountIds.contains(bank.id);
        final isPasswordUnmasked = _unmaskedPasswordIds.contains(bank.id);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: ObsidianTokens.emeraldSuccess.withValues(alpha: 0.2),
                  child: const Icon(Icons.account_balance, color: ObsidianTokens.emeraldSuccess, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bank.bankName,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: ObsidianTokens.platinum),
                      ),
                      Text(
                        '${bank.accountHolderName} • ${bank.accountType} Account',
                        style: const TextStyle(fontSize: 13, color: ObsidianTokens.mutedSilver),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: ObsidianTokens.emeraldSuccess),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => BankDetailScreen(bankAccount: bank)),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Divider(color: ObsidianTokens.slateBorder),
            const SizedBox(height: 16),

            _buildSectionCard(
              title: 'ACCOUNT DETAILS',
              icon: Icons.numbers,
              children: [
                _buildFieldRow(
                  label: 'ACCOUNT NUMBER',
                  value: isAccountUnmasked ? bank.accountNumber : bank.maskedAccountNumber,
                  allowCopy: true,
                  copyValue: bank.accountNumber,
                  onToggleMask: () {
                    setState(() {
                      if (isAccountUnmasked) {
                        _unmaskedAccountIds.remove(bank.id);
                      } else {
                        _unmaskedAccountIds.add(bank.id);
                      }
                    });
                  },
                  isMasked: !isAccountUnmasked,
                ),
                if (bank.ifsc.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _buildFieldRow(label: 'IFSC / ROUTING CODE', value: bank.ifsc, allowCopy: true),
                ],
                if (bank.branch.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _buildFieldRow(label: 'BRANCH NAME', value: bank.branch),
                ],
              ],
            ),

            if (bank.customerId.isNotEmpty || bank.netBankingUserId.isNotEmpty || bank.netBankingPassword.isNotEmpty) ...[
              const SizedBox(height: 20),
              _buildSectionCard(
                title: 'NETBANKING & ONLINE ACCESS',
                icon: Icons.vpn_key_outlined,
                children: [
                  if (bank.customerId.isNotEmpty)
                    _buildFieldRow(label: 'CUSTOMER ID / CIF', value: bank.customerId, allowCopy: true),
                  if (bank.netBankingUserId.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _buildFieldRow(label: 'NETBANKING USER ID', value: bank.netBankingUserId, allowCopy: true),
                  ],
                  if (bank.netBankingPassword.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _buildFieldRow(
                      label: 'NETBANKING PASSWORD',
                      value: isPasswordUnmasked ? bank.netBankingPassword : bank.maskedNetBankingPassword,
                      allowCopy: true,
                      copyValue: bank.netBankingPassword,
                      onToggleMask: () {
                        setState(() {
                          if (isPasswordUnmasked) {
                            _unmaskedPasswordIds.remove(bank.id);
                          } else {
                            _unmaskedPasswordIds.add(bank.id);
                          }
                        });
                      },
                      isMasked: !isPasswordUnmasked,
                    ),
                  ],
                ],
              ),
            ],

            if (bank.notes.isNotEmpty) ...[
              const SizedBox(height: 20),
              _buildSectionCard(
                title: 'BANKING NOTES',
                icon: Icons.note_outlined,
                children: [
                  Text(bank.notes, style: const TextStyle(fontSize: 14, color: ObsidianTokens.platinum, height: 1.4)),
                ],
              ),
            ],
          ],
        );
      },
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const BankDetailScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Bank Account'),
        backgroundColor: ObsidianTokens.emeraldSuccess,
      ),
    );
  }

  Widget _buildSectionCard({required String title, required IconData icon, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ObsidianTokens.midnight,
        borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
        border: Border.all(color: ObsidianTokens.slateBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: ObsidianTokens.emeraldSuccess),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: ObsidianTokens.emeraldSuccess, letterSpacing: 1.2)),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _buildFieldRow({
    required String label,
    required String value,
    bool allowCopy = false,
    String? copyValue,
    VoidCallback? onToggleMask,
    bool isMasked = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: ObsidianTokens.mutedSilver, letterSpacing: 1.0)),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                value,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: ObsidianTokens.platinum, fontFamily: 'monospace'),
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
                    icon: const Icon(Icons.copy_outlined, size: 18, color: ObsidianTokens.emeraldSuccess),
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
    );
  }
}
