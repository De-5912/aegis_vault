import 'package:flutter/material.dart';
import '../../app/tokens.dart';
import '../../core/crypto/password_generator.dart';
import '../../shared/widgets/aegis_text_field.dart';
import '../../shared/widgets/obsidian_button.dart';
import 'auth_setup_screen.dart';

class CreateVaultScreen extends StatefulWidget {
  const CreateVaultScreen({super.key});

  @override
  State<CreateVaultScreen> createState() => _CreateVaultScreenState();
}

class _CreateVaultScreenState extends State<CreateVaultScreen> {
  final _passphraseController = TextEditingController();
  final _confirmController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  double _entropy = 0;
  String _strengthLabel = 'Empty';

  void _updateStrength(String val) {
    setState(() {
      _entropy = PasswordGenerator.calculateEntropy(val);
      _strengthLabel = PasswordGenerator.getStrengthLabel(_entropy);
    });
  }

  Color _getStrengthColor() {
    if (_entropy < 28) return ObsidianTokens.crimsonError;
    if (_entropy < 36) return ObsidianTokens.amberWarning;
    if (_entropy < 60) return ObsidianTokens.imperialViolet;
    return ObsidianTokens.emeraldSuccess;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Master Passphrase Setup'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.vpn_key_outlined,
                  size: 48,
                  color: ObsidianTokens.imperialViolet,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Create Master Passphrase',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: ObsidianTokens.platinum,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your Master Passphrase derives the master encryption key using Argon2id KDF. Write it down securely—it cannot be reset by anyone.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: ObsidianTokens.mutedSilver,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 32),
                AegisTextField(
                  controller: _passphraseController,
                  label: 'Master Passphrase',
                  hint: 'Min 8 characters',
                  isPassword: true,
                  onChanged: _updateStrength,
                  validator: (val) {
                    if (val == null || val.length < 8) {
                      return 'Passphrase must be at least 8 characters long';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                if (_passphraseController.text.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Strength: $_strengthLabel',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _getStrengthColor(),
                        ),
                      ),
                      Text(
                        '${_entropy.toStringAsFixed(1)} bits entropy',
                        style: const TextStyle(fontSize: 12, color: ObsidianTokens.mutedSilver),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: (_entropy / 100).clamp(0.05, 1.0),
                    backgroundColor: ObsidianTokens.graphite,
                    color: _getStrengthColor(),
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 16),
                ],
                AegisTextField(
                  controller: _confirmController,
                  label: 'Confirm Master Passphrase',
                  hint: 'Re-enter master passphrase',
                  isPassword: true,
                  validator: (val) {
                    if (val != _passphraseController.text) {
                      return 'Passphrases do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ObsidianTokens.amberWarning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
                    border: Border.all(color: ObsidianTokens.amberWarning.withValues(alpha: 0.4)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: ObsidianTokens.amberWarning),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Aegis Vault is zero-knowledge. If you lose your passphrase and recovery key, your encrypted data cannot be recovered.',
                          style: TextStyle(fontSize: 12, height: 1.4, color: ObsidianTokens.platinum),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                ObsidianButton(
                  label: 'Next: Local PIN & Biometrics',
                  icon: Icons.arrow_forward,
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AuthSetupScreen(
                            masterPassphrase: _passphraseController.text,
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
