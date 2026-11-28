import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../app/tokens.dart';
import '../../core/crypto/password_generator.dart';
import '../../core/security/auth_service.dart';
import '../../shared/models/credential_item.dart';
import '../../shared/widgets/aegis_text_field.dart';
import '../../shared/widgets/obsidian_button.dart';

class CredentialDetailScreen extends StatefulWidget {
  final CredentialItem? credential;

  const CredentialDetailScreen({super.key, this.credential});

  @override
  State<CredentialDetailScreen> createState() => _CredentialDetailScreenState();
}

class _CredentialDetailScreenState extends State<CredentialDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _usernameController;
  late TextEditingController _passwordController;
  late TextEditingController _websiteController;
  late TextEditingController _notesController;
  
  String _selectedCategory = 'Websites';

  bool get _isEditing => widget.credential != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.credential?.title ?? '');
    _usernameController = TextEditingController(text: widget.credential?.username ?? '');
    _passwordController = TextEditingController(text: widget.credential?.password ?? '');
    _websiteController = TextEditingController(text: widget.credential?.website ?? '');
    _notesController = TextEditingController(text: widget.credential?.notes ?? '');
    
    if (widget.credential != null) {
      _selectedCategory = CredentialItem.normalizeCategory(widget.credential!.category);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _websiteController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _generateStrongPassword() {
    final password = PasswordGenerator.generatePassword(
      const PasswordGeneratorOptions(length: 20),
    );
    setState(() {
      _passwordController.text = password;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Generated 20-character secure password')),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final authService = context.read<AuthService>();
    final currentVault = authService.vaultData;
    if (currentVault == null) return;

    final newItem = CredentialItem(
      id: widget.credential?.id ?? const Uuid().v4(),
      title: _titleController.text.trim(),
      username: _usernameController.text.trim(),
      password: _passwordController.text,
      website: _websiteController.text.trim(),
      category: _selectedCategory,
      notes: _notesController.text.trim(),
      updatedAt: DateTime.now(),
    );

    final updatedCredentials = List<CredentialItem>.from(currentVault.credentials);
    if (_isEditing) {
      final index = updatedCredentials.indexWhere((c) => c.id == newItem.id);
      if (index >= 0) {
        updatedCredentials[index] = newItem;
      } else {
        updatedCredentials.add(newItem);
      }
    } else {
      updatedCredentials.add(newItem);
    }

    final newVault = currentVault.copyWith(credentials: updatedCredentials);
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
        title: const Text('Delete Credential', style: TextStyle(color: ObsidianTokens.platinum)),
        content: Text('Are you sure you want to delete "${widget.credential?.title}"?', style: const TextStyle(color: ObsidianTokens.mutedSilver)),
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

    final updatedCredentials = currentVault.credentials.where((c) => c.id != widget.credential!.id).toList();
    final newVault = currentVault.copyWith(credentials: updatedCredentials);
    await authService.saveVaultData(newVault);

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Credential' : 'Add Credential'),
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
                  controller: _titleController,
                  label: 'Title / Service Name',
                  hint: 'e.g. GitHub, Google, Netflix',
                  validator: (val) => val == null || val.trim().isEmpty ? 'Title is required' : null,
                ),
                const SizedBox(height: 16),
                AegisTextField(
                  controller: _usernameController,
                  label: 'Username / Email',
                  hint: 'e.g. user@example.com',
                  allowCopy: true,
                ),
                const SizedBox(height: 16),
                AegisTextField(
                  controller: _passwordController,
                  label: 'Password',
                  hint: 'Enter or generate password',
                  isPassword: true, // Default masked behavior enforced here
                  allowCopy: true,
                  validator: (val) => val == null || val.isEmpty ? 'Password is required' : null,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _generateStrongPassword,
                    icon: const Icon(Icons.auto_awesome, size: 18, color: ObsidianTokens.imperialViolet),
                    label: const Text('Generate Strong Password', style: TextStyle(color: ObsidianTokens.imperialViolet)),
                  ),
                ),
                const SizedBox(height: 16),
                AegisTextField(
                  controller: _websiteController,
                  label: 'Website / App URL',
                  hint: 'e.g. https://github.com',
                ),
                const SizedBox(height: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Category', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: ObsidianTokens.platinum)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCategory,
                      dropdownColor: ObsidianTokens.midnight,
                      items: const [
                        DropdownMenuItem(value: 'Websites', child: Text('Websites')),
                        DropdownMenuItem(value: 'Applications', child: Text('Applications')),
                        DropdownMenuItem(value: 'Banking', child: Text('Banking')),
                        DropdownMenuItem(value: 'Email', child: Text('Email')),
                        DropdownMenuItem(value: 'Social', child: Text('Social')),
                        DropdownMenuItem(value: 'Work', child: Text('Work')),
                        DropdownMenuItem(value: 'Personal', child: Text('Personal')),
                        DropdownMenuItem(value: 'Other', child: Text('Other')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedCategory = val);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                AegisTextField(
                  controller: _notesController,
                  label: 'Notes (Optional)',
                  hint: 'Additional security notes...',
                  maxLines: 3,
                ),
                const SizedBox(height: 32),
                ObsidianButton(
                  label: 'Save Credential',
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
