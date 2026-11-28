import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../app/tokens.dart';
import '../../core/security/auth_service.dart';
import '../../shared/models/secure_note_item.dart';
import '../../shared/widgets/aegis_text_field.dart';
import '../../shared/widgets/obsidian_button.dart';

class NoteDetailScreen extends StatefulWidget {
  final SecureNoteItem? noteItem;

  const NoteDetailScreen({super.key, this.noteItem});

  @override
  State<NoteDetailScreen> createState() => _NoteDetailScreenState();
}

class _NoteDetailScreenState extends State<NoteDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late TextEditingController _categoryController;

  bool get _isEditing => widget.noteItem != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.noteItem?.title ?? '');
    _contentController = TextEditingController(text: widget.noteItem?.content ?? '');
    _categoryController = TextEditingController(text: widget.noteItem?.category ?? 'General');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final authService = context.read<AuthService>();
    final currentVault = authService.vaultData;
    if (currentVault == null) return;

    final newItem = SecureNoteItem(
      id: widget.noteItem?.id ?? const Uuid().v4(),
      title: _titleController.text.trim(),
      content: _contentController.text,
      category: _categoryController.text.trim().isEmpty ? 'General' : _categoryController.text.trim(),
      updatedAt: DateTime.now(),
    );

    final updatedNotes = List<SecureNoteItem>.from(currentVault.notes);
    if (_isEditing) {
      final index = updatedNotes.indexWhere((n) => n.id == newItem.id);
      if (index >= 0) {
        updatedNotes[index] = newItem;
      } else {
        updatedNotes.add(newItem);
      }
    } else {
      updatedNotes.add(newItem);
    }

    final newVault = currentVault.copyWith(notes: updatedNotes);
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
        title: const Text('Delete Secure Note', style: TextStyle(color: ObsidianTokens.platinum)),
        content: Text('Are you sure you want to delete "${widget.noteItem?.title}"?', style: const TextStyle(color: ObsidianTokens.mutedSilver)),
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

    final updatedNotes = currentVault.notes.where((n) => n.id != widget.noteItem!.id).toList();
    final newVault = currentVault.copyWith(notes: updatedNotes);
    await authService.saveVaultData(newVault);

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Secure Note' : 'Add Secure Note'),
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
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AegisTextField(
                  controller: _titleController,
                  label: 'Note Title',
                  hint: 'e.g. Master Recovery Phrase, API Keys',
                  validator: (val) => val == null || val.trim().isEmpty ? 'Title is required' : null,
                ),
                const SizedBox(height: 16),
                AegisTextField(
                  controller: _categoryController,
                  label: 'Category',
                  hint: 'e.g. Personal, Work, Crypto',
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: AegisTextField(
                    controller: _contentController,
                    label: 'Note Content (Encrypted at Rest)',
                    hint: 'Enter your sensitive notes here...',
                    maxLines: 15,
                    allowCopy: true,
                    validator: (val) => val == null || val.trim().isEmpty ? 'Content cannot be empty' : null,
                  ),
                ),
                const SizedBox(height: 24),
                ObsidianButton(
                  label: 'Save Secure Note',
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
