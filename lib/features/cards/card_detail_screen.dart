import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../app/tokens.dart';
import '../../core/security/auth_service.dart';
import '../../shared/models/card_item.dart';
import '../../shared/widgets/aegis_text_field.dart';
import '../../shared/widgets/obsidian_button.dart';

class CardDetailScreen extends StatefulWidget {
  final CardItem? cardItem;

  const CardDetailScreen({super.key, this.cardItem});

  @override
  State<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends State<CardDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _bankNameController;
  late TextEditingController _cardNicknameController;
  late TextEditingController _cardholderNameController;
  late TextEditingController _cardNumberController;
  late TextEditingController _expirationMonthController;
  late TextEditingController _expirationYearController;
  late TextEditingController _notesController;

  String _cardNetwork = 'Visa';
  String _cardCategory = 'Credit';

  bool get _isEditing => widget.cardItem != null;

  @override
  void initState() {
    super.initState();
    _bankNameController = TextEditingController(text: widget.cardItem?.bankName ?? '');
    _cardNicknameController = TextEditingController(text: widget.cardItem?.cardNickname ?? '');
    _cardholderNameController = TextEditingController(text: widget.cardItem?.cardholderName ?? '');
    _cardNumberController = TextEditingController(text: widget.cardItem?.cardNumber ?? '');
    _expirationMonthController = TextEditingController(text: widget.cardItem?.expirationMonth ?? '');
    _expirationYearController = TextEditingController(text: widget.cardItem?.expirationYear ?? '');
    _notesController = TextEditingController(text: widget.cardItem?.notes ?? '');

    if (widget.cardItem != null) {
      _cardNetwork = widget.cardItem!.cardNetwork;
      _cardCategory = widget.cardItem!.cardCategory;
    }
  }

  @override
  void dispose() {
    _bankNameController.dispose();
    _cardNicknameController.dispose();
    _cardholderNameController.dispose();
    _cardNumberController.dispose();
    _expirationMonthController.dispose();
    _expirationYearController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final authService = context.read<AuthService>();
    final currentVault = authService.vaultData;
    if (currentVault == null) return;

    final newItem = CardItem(
      id: widget.cardItem?.id ?? const Uuid().v4(),
      bankName: _bankNameController.text.trim(),
      cardNickname: _cardNicknameController.text.trim(),
      cardholderName: _cardholderNameController.text.trim(),
      cardNumber: _cardNumberController.text.trim(),
      expirationMonth: _expirationMonthController.text.trim(),
      expirationYear: _expirationYearController.text.trim(),
      cardNetwork: _cardNetwork,
      cardCategory: _cardCategory,
      notes: _notesController.text.trim(),
      updatedAt: DateTime.now(),
    );

    final updatedCards = List<CardItem>.from(currentVault.cards);
    if (_isEditing) {
      final index = updatedCards.indexWhere((c) => c.id == newItem.id);
      if (index >= 0) {
        updatedCards[index] = newItem;
      } else {
        updatedCards.add(newItem);
      }
    } else {
      updatedCards.add(newItem);
    }

    final newVault = currentVault.copyWith(cards: updatedCards);
    await authService.saveVaultData(newVault);

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ObsidianTokens.midnight,
        title: const Text('Delete Payment Card', style: TextStyle(color: ObsidianTokens.platinum)),
        content: Text('Are you sure you want to delete "${widget.cardItem?.cardNickname}"?', style: const TextStyle(color: ObsidianTokens.mutedSilver)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel', style: TextStyle(color: ObsidianTokens.mutedSilver))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: ObsidianTokens.crimsonError),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final authService = context.read<AuthService>();
    final currentVault = authService.vaultData;
    if (currentVault == null) return;

    final updatedCards = currentVault.cards.where((c) => c.id != widget.cardItem!.id).toList();
    final newVault = currentVault.copyWith(cards: updatedCards);
    await authService.saveVaultData(newVault);

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Payment Card' : 'Add Payment Card'),
        actions: [
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: ObsidianTokens.crimsonError),
              onPressed: _delete,
              tooltip: 'Delete',
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AegisTextField(
                  controller: _bankNameController,
                  label: 'Bank / Issuing Institution',
                  hint: 'e.g. Chase, HDFC, Barclays',
                  validator: (val) => val == null || val.trim().isEmpty ? 'Bank name is required' : null,
                ),
                const SizedBox(height: 16),
                AegisTextField(
                  controller: _cardNicknameController,
                  label: 'Card Nickname',
                  hint: 'e.g. Sapphire Rewards, Platinum Debit',
                  validator: (val) => val == null || val.trim().isEmpty ? 'Card nickname is required' : null,
                ),
                const SizedBox(height: 16),
                AegisTextField(
                  controller: _cardholderNameController,
                  label: 'Cardholder Name',
                  hint: 'e.g. JOHN DOE',
                ),
                const SizedBox(height: 16),
                AegisTextField(
                  controller: _cardNumberController,
                  label: 'Card Number',
                  hint: '16-digit card number',
                  keyboardType: TextInputType.number,
                  allowCopy: true,
                  validator: (val) => val == null || val.trim().isEmpty ? 'Card number is required' : null,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: AegisTextField(
                        controller: _expirationMonthController,
                        label: 'Exp Month (MM)',
                        hint: '05',
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: AegisTextField(
                        controller: _expirationYearController,
                        label: 'Exp Year (YY)',
                        hint: '28',
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Card Network', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: ObsidianTokens.platinum)),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            initialValue: _cardNetwork,
                            items: const [
                              DropdownMenuItem(value: 'Visa', child: Text('Visa')),
                              DropdownMenuItem(value: 'Mastercard', child: Text('Mastercard')),
                              DropdownMenuItem(value: 'Amex', child: Text('American Express')),
                              DropdownMenuItem(value: 'Discover', child: Text('Discover')),
                              DropdownMenuItem(value: 'RuPay', child: Text('RuPay')),
                              DropdownMenuItem(value: 'Other', child: Text('Other')),
                            ],
                            onChanged: (val) {
                              if (val != null) setState(() => _cardNetwork = val);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Category', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: ObsidianTokens.platinum)),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            initialValue: _cardCategory,
                            items: const [
                              DropdownMenuItem(value: 'Credit', child: Text('Credit Card')),
                              DropdownMenuItem(value: 'Debit', child: Text('Debit Card')),
                              DropdownMenuItem(value: 'Prepaid', child: Text('Prepaid Card')),
                            ],
                            onChanged: (val) {
                              if (val != null) setState(() => _cardCategory = val);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                AegisTextField(
                  controller: _notesController,
                  label: 'Notes (Optional)',
                  hint: 'Billing zip code, support phone...',
                  maxLines: 3,
                ),
                const SizedBox(height: 32),
                ObsidianButton(
                  label: 'Save Payment Card',
                  icon: Icons.save_outlined,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
