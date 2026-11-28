import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../app/theme.dart';
import '../../core/security/auth_service.dart';
import '../../shared/models/bank_account_item.dart';
import '../../shared/widgets/aegis_text_field.dart';

class BankDetailScreen extends StatefulWidget {
  final BankAccountItem? bankAccount;

  const BankDetailScreen({super.key, this.bankAccount});

  @override
  State<BankDetailScreen> createState() => _BankDetailScreenState();
}

class _BankDetailScreenState extends State<BankDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _bankNameController;
  late TextEditingController _accountHolderController;
  late TextEditingController _accountNumberController;
  late TextEditingController _ifscController;
  late TextEditingController _branchController;
  late TextEditingController _customerIdController;
  late TextEditingController _netBankingUserIdController;
  late TextEditingController _netBankingPasswordController;
  late TextEditingController _notesController;

  String _accountType = 'Savings';
  String? _linkedCredentialId;

  bool get _isEditing => widget.bankAccount != null;

  @override
  void initState() {
    super.initState();
    _bankNameController = TextEditingController(text: widget.bankAccount?.bankName ?? '');
    _accountHolderController = TextEditingController(text: widget.bankAccount?.accountHolderName ?? '');
    _accountNumberController = TextEditingController(text: widget.bankAccount?.accountNumber ?? '');
    _ifscController = TextEditingController(text: widget.bankAccount?.ifsc ?? '');
    _branchController = TextEditingController(text: widget.bankAccount?.branch ?? '');
    _customerIdController = TextEditingController(text: widget.bankAccount?.customerId ?? '');
    _netBankingUserIdController = TextEditingController(text: widget.bankAccount?.netBankingUserId ?? '');
    _netBankingPasswordController = TextEditingController(text: widget.bankAccount?.netBankingPassword ?? '');
    _notesController = TextEditingController(text: widget.bankAccount?.notes ?? '');

    if (widget.bankAccount != null) {
      _accountType = widget.bankAccount!.accountType;
      _linkedCredentialId = widget.bankAccount!.linkedCredentialId;
    }
  }

  @override
  void dispose() {
    _bankNameController.dispose();
    _accountHolderController.dispose();
    _accountNumberController.dispose();
    _ifscController.dispose();
    _branchController.dispose();
    _customerIdController.dispose();
    _netBankingUserIdController.dispose();
    _netBankingPasswordController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final authService = context.read<AuthService>();
    final currentVault = authService.vaultData;
    if (currentVault == null) return;

    final newItem = BankAccountItem(
      id: widget.bankAccount?.id ?? const Uuid().v4(),
      bankName: _bankNameController.text.trim(),
      accountHolderName: _accountHolderController.text.trim(),
      accountNumber: _accountNumberController.text.trim(),
      ifsc: _ifscController.text.trim(),
      branch: _branchController.text.trim(),
      accountType: _accountType,
      customerId: _customerIdController.text.trim(),
      netBankingUserId: _netBankingUserIdController.text.trim(),
      netBankingPassword: _netBankingPasswordController.text,
      linkedCredentialId: _linkedCredentialId,
      notes: _notesController.text.trim(),
      updatedAt: DateTime.now(),
    );

    final updatedBanks = List<BankAccountItem>.from(currentVault.bankAccounts);
    if (_isEditing) {
      final index = updatedBanks.indexWhere((b) => b.id == newItem.id);
      if (index >= 0) {
        updatedBanks[index] = newItem;
      } else {
        updatedBanks.add(newItem);
      }
    } else {
      updatedBanks.add(newItem);
    }

    final newVault = currentVault.copyWith(bankAccounts: updatedBanks);
    await authService.saveVaultData(newVault);

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Bank Account'),
        content: Text('Are you sure you want to delete "${widget.bankAccount?.bankName}" account?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AegisTheme.dangerRose),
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

    final updatedBanks = currentVault.bankAccounts.where((b) => b.id != widget.bankAccount!.id).toList();
    final newVault = currentVault.copyWith(bankAccounts: updatedBanks);
    await authService.saveVaultData(newVault);

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final credentials = authService.vaultData?.credentials ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Bank Account' : 'Add Bank Account'),
        actions: [
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AegisTheme.dangerRose),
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
                  label: 'Bank Name',
                  hint: 'e.g. Bank of America, HDFC, Chase',
                  validator: (val) => val == null || val.trim().isEmpty ? 'Bank name is required' : null,
                ),
                const SizedBox(height: 16),
                AegisTextField(
                  controller: _accountHolderController,
                  label: 'Account Holder Name',
                  hint: 'e.g. John Doe',
                  validator: (val) => val == null || val.trim().isEmpty ? 'Account holder is required' : null,
                ),
                const SizedBox(height: 16),
                AegisTextField(
                  controller: _accountNumberController,
                  label: 'Account Number',
                  hint: 'Enter full account number',
                  keyboardType: TextInputType.number,
                  allowCopy: true,
                  validator: (val) => val == null || val.trim().isEmpty ? 'Account number is required' : null,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: AegisTextField(
                        controller: _ifscController,
                        label: 'IFSC / Routing Code',
                        hint: 'e.g. HDFC0001234',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Account Type', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            initialValue: _accountType,
                            items: const [
                              DropdownMenuItem(value: 'Savings', child: Text('Savings')),
                              DropdownMenuItem(value: 'Checking', child: Text('Checking')),
                              DropdownMenuItem(value: 'Salary', child: Text('Salary')),
                              DropdownMenuItem(value: 'Fixed Deposit', child: Text('Fixed Deposit')),
                            ],
                            onChanged: (val) {
                              if (val != null) setState(() => _accountType = val);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                AegisTextField(
                  controller: _branchController,
                  label: 'Branch Name',
                  hint: 'e.g. Downtown Branch',
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 16),
                const Text(
                  'NetBanking & Online Credentials',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AegisTheme.accentEmerald),
                ),
                const SizedBox(height: 16),
                AegisTextField(
                  controller: _customerIdController,
                  label: 'Customer ID / CIF Number',
                  hint: 'Alphanumeric Customer ID',
                  allowCopy: true,
                ),
                const SizedBox(height: 16),
                AegisTextField(
                  controller: _netBankingUserIdController,
                  label: 'NetBanking User ID',
                  hint: 'Online Banking Username',
                  allowCopy: true,
                ),
                const SizedBox(height: 16),
                AegisTextField(
                  controller: _netBankingPasswordController,
                  label: 'NetBanking Password',
                  hint: 'Encrypted at rest inside vault',
                  isPassword: true,
                  allowCopy: true,
                ),
                if (credentials.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Link to Saved Credential (Optional)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String?>(
                        initialValue: _linkedCredentialId,
                        items: [
                          const DropdownMenuItem<String?>(value: null, child: Text('None (Standalone)')),
                          ...credentials.map((c) => DropdownMenuItem<String?>(
                                value: c.id,
                                child: Text('${c.title} (${c.username})'),
                              )),
                        ],
                        onChanged: (val) {
                          setState(() => _linkedCredentialId = val);
                        },
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                AegisTextField(
                  controller: _notesController,
                  label: 'Notes (Optional)',
                  hint: 'SWIFT code, support contacts...',
                  maxLines: 3,
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: _save,
                  child: const Text('Save Bank Account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
