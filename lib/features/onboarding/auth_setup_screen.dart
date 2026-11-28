import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/tokens.dart';
import '../../core/security/auth_service.dart';
import '../../core/utilities/clipboard_service.dart';
import '../../shared/widgets/aegis_text_field.dart';
import '../../shared/widgets/obsidian_button.dart';

class AuthSetupScreen extends StatefulWidget {
  final String masterPassphrase;

  const AuthSetupScreen({
    super.key,
    required this.masterPassphrase,
  });

  @override
  State<AuthSetupScreen> createState() => _AuthSetupScreenState();
}

class _AuthSetupScreenState extends State<AuthSetupScreen> {
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _enableBiometrics = true;
  bool _isLoading = false;
  String? _recoveryKey;

  Future<void> _createVault() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final authService = context.read<AuthService>();
      final key = await authService.createVault(
        masterPassphrase: widget.masterPassphrase,
        pin: _pinController.text,
        enableBiometrics: _enableBiometrics,
      );

      setState(() {
        _recoveryKey = key;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating vault: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Local Security Setup'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: _recoveryKey != null ? _buildRecoveryKeyView() : _buildSetupForm(),
        ),
      ),
    );
  }

  Widget _buildSetupForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.pin_outlined,
            size: 48,
            color: ObsidianTokens.imperialViolet,
          ),
          const SizedBox(height: 16),
          const Text(
            'Stage 2 Independent PIN',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: ObsidianTokens.platinum,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Set a 4 to 8 digit Aegis PIN for Stage 2 unlock on this device.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: ObsidianTokens.mutedSilver,
            ),
          ),
          const SizedBox(height: 32),
          AegisTextField(
            controller: _pinController,
            label: 'Aegis Local PIN',
            hint: '4 - 8 digits',
            isPassword: true,
            keyboardType: TextInputType.number,
            validator: (val) {
              if (val == null || val.length < 4 || val.length > 8 || int.tryParse(val) == null) {
                return 'PIN must be between 4 and 8 digits';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          AegisTextField(
            controller: _confirmPinController,
            label: 'Confirm Local PIN',
            hint: 'Re-enter PIN',
            isPassword: true,
            keyboardType: TextInputType.number,
            validator: (val) {
              if (val != _pinController.text) {
                return 'PINs do not match';
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          SwitchListTile(
            value: _enableBiometrics,
            onChanged: (val) {
              setState(() {
                _enableBiometrics = val;
              });
            },
            title: const Text('Enable Stage 1 Device Auth', style: TextStyle(fontWeight: FontWeight.w700, color: ObsidianTokens.platinum)),
            subtitle: const Text('Windows Hello / Fingerprint / Biometrics'),
            activeThumbColor: ObsidianTokens.imperialViolet,
            contentPadding: EdgeInsets.zero,
          ),
          const SizedBox(height: 32),
          ObsidianButton(
            label: 'Initialize & Encrypt Vault',
            icon: Icons.shield,
            isLoading: _isLoading,
            onPressed: _createVault,
          ),
        ],
      ),
    );
  }

  Widget _buildRecoveryKeyView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          Icons.verified_user_outlined,
          size: 56,
          color: ObsidianTokens.emeraldSuccess,
        ),
        const SizedBox(height: 16),
        const Text(
          'Emergency Recovery Key',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: ObsidianTokens.platinum,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Save this emergency recovery key in a secure physical location. It decrypts your vault if your Master Passphrase or device hardware is destroyed.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, height: 1.4, color: ObsidianTokens.mutedSilver),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: ObsidianTokens.midnight,
            borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
            border: Border.all(color: ObsidianTokens.emeraldSuccess, width: 1.5),
          ),
          child: SelectableText(
            _recoveryKey!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.0,
              fontFamily: 'monospace',
              color: ObsidianTokens.emeraldSuccess,
            ),
          ),
        ),
        const SizedBox(height: 16),
        ObsidianButton(
          label: 'Copy Recovery Key',
          icon: Icons.copy,
          style: ObsidianButtonStyle.secondary,
          onPressed: () {
            ClipboardService.copyWithAutoClear(
              _recoveryKey!,
              onCleared: () {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Recovery key cleared from clipboard')),
                  );
                }
              },
            );
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Recovery key copied to clipboard')),
            );
          },
        ),
        const SizedBox(height: 24),
        ObsidianButton(
          label: 'I Have Saved My Recovery Key',
          icon: Icons.check_circle_outline,
          style: ObsidianButtonStyle.gold,
          onPressed: () {
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
        ),
      ],
    );
  }
}
