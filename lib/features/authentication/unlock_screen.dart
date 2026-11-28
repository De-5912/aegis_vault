import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/tokens.dart';
import '../../core/security/auth_service.dart';
import '../../shared/widgets/aegis_text_field.dart';
import '../../shared/widgets/obsidian_button.dart';
import '../../shared/widgets/obsidian_shield_header.dart';

class UnlockScreen extends StatefulWidget {
  const UnlockScreen({super.key});

  @override
  State<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<UnlockScreen> {
  final _pinController = TextEditingController();
  final _passphraseController = TextEditingController();
  Timer? _countdownTimer;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _startLockoutCountdownIfNeeded();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tryAutoStage1DeviceAuth();
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pinController.dispose();
    _passphraseController.dispose();
    super.dispose();
  }

  void _startLockoutCountdownIfNeeded() {
    final authService = context.read<AuthService>();
    if (authService.isLockedOut) {
      _countdownTimer?.cancel();
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        if (!authService.isLockedOut) {
          timer.cancel();
        }
        setState(() {});
      });
    }
  }

  Future<void> _tryAutoStage1DeviceAuth() async {
    final authService = context.read<AuthService>();
    if (authService.biometricAvailable && authService.biometricEnabled && !authService.stage1DeviceAuthPassed && !authService.isLockedOut) {
      try {
        await authService.executeStage1DeviceAuth();
      } catch (_) {
        // Stage 1 failed or cancelled, user can tap to retry
      }
    }
  }

  Future<void> _unlockWithPin() async {
    final authService = context.read<AuthService>();
    if (authService.isLockedOut) return;
    if (_pinController.text.trim().isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await authService.unlockWithPin(_pinController.text);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
      _startLockoutCountdownIfNeeded();
    }
  }

  Future<void> _showMasterPassphraseDialog() async {
    _passphraseController.clear();
    return showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: ObsidianTokens.midnight,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
            side: const BorderSide(color: ObsidianTokens.slateBorder),
          ),
          title: const Text(
            'Master Passphrase / Recovery Key',
            style: TextStyle(color: ObsidianTokens.platinum, fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter your Master Passphrase or 64-character Emergency Recovery Key:',
                style: TextStyle(fontSize: 13, color: ObsidianTokens.mutedSilver),
              ),
              const SizedBox(height: 16),
              AegisTextField(
                controller: _passphraseController,
                label: 'Passphrase or Key',
                isPassword: true,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel', style: TextStyle(color: ObsidianTokens.mutedSilver)),
            ),
            ElevatedButton(
              onPressed: () async {
                final authService = context.read<AuthService>();
                final text = _passphraseController.text.trim();
                Navigator.of(dialogContext).pop();

                setState(() {
                  _isLoading = true;
                  _errorMessage = null;
                });

                try {
                  if (text.contains('-') && text.length > 20) {
                    await authService.unlockWithRecoveryKey(text);
                  } else {
                    await authService.unlockWithMasterPassphrase(text);
                  }
                } catch (e) {
                  setState(() {
                    _isLoading = false;
                    _errorMessage = e.toString().replaceAll('Exception: ', '');
                  });
                }
              },
              child: const Text('Decrypt & Unlock'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              const ObsidianShieldHeader(
                title: 'AEGIS VAULT',
                subtitle: 'Universal 2-Stage Multifactor Protected Vault',
                icon: Icons.shield,
              ),
              const SizedBox(height: 36),

              if (authService.isLockedOut) ...[
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: ObsidianTokens.crimsonError.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
                    border: Border.all(color: ObsidianTokens.crimsonError),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.timer_outlined, color: ObsidianTokens.crimsonError, size: 36),
                      const SizedBox(height: 12),
                      const Text(
                        'Locked Out Due to Repeated Failed PINs',
                        style: TextStyle(fontWeight: FontWeight.w800, color: ObsidianTokens.crimsonError, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Retry in ${authService.lockoutSecondsRemaining} seconds',
                        style: const TextStyle(fontSize: 14, color: ObsidianTokens.platinum),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ] else ...[
                // STAGE 1 CARD
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: ObsidianTokens.midnight,
                    borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
                    border: Border.all(
                      color: authService.stage1DeviceAuthPassed
                          ? ObsidianTokens.emeraldSuccess
                          : ObsidianTokens.slateBorder,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: authService.stage1DeviceAuthPassed
                            ? ObsidianTokens.emeraldSuccess.withValues(alpha: 0.2)
                            : ObsidianTokens.imperialViolet.withValues(alpha: 0.2),
                        child: Icon(
                          authService.stage1DeviceAuthPassed ? Icons.check_circle : Icons.fingerprint,
                          color: authService.stage1DeviceAuthPassed
                              ? ObsidianTokens.emeraldSuccess
                              : ObsidianTokens.imperialViolet,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Stage 1: Trusted Device Auth',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: authService.stage1DeviceAuthPassed
                                    ? ObsidianTokens.emeraldSuccess
                                    : ObsidianTokens.platinum,
                              ),
                            ),
                            Text(
                              !authService.biometricAvailable
                                  ? 'Device biometrics unsupported on hardware'
                                  : authService.stage1DeviceAuthPassed
                                      ? 'Windows Hello / Biometric Passed'
                                      : 'Tap to authenticate Windows Hello / Fingerprint',
                              style: const TextStyle(fontSize: 12, color: ObsidianTokens.mutedSilver),
                            ),
                          ],
                        ),
                      ),
                      if (authService.biometricAvailable && authService.biometricEnabled && !authService.stage1DeviceAuthPassed)
                        TextButton(
                          onPressed: _tryAutoStage1DeviceAuth,
                          child: const Text('Verify'),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // STAGE 2 PANEL (PIN ENTRY)
                Opacity(
                  opacity: (!authService.biometricEnabled || authService.stage1DeviceAuthPassed) ? 1.0 : 0.4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AegisTextField(
                        controller: _pinController,
                        label: 'Stage 2: Independent Aegis Vault PIN',
                        hint: 'Enter 4-8 digit PIN',
                        isPassword: true,
                        keyboardType: TextInputType.number,
                        onChanged: (val) {
                          if (val.length >= 4 && (!authService.biometricEnabled || authService.stage1DeviceAuthPassed)) {
                            _unlockWithPin();
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      if (_errorMessage != null) ...[
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: ObsidianTokens.crimsonError, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 12),
                      ],
                      ObsidianButton(
                        label: 'Unlock Encrypted Vault',
                        icon: Icons.lock_open,
                        isLoading: _isLoading,
                        onPressed: (!authService.biometricEnabled || authService.stage1DeviceAuthPassed) ? _unlockWithPin : null,
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 32),
              Center(
                child: TextButton.icon(
                  onPressed: _showMasterPassphraseDialog,
                  icon: const Icon(Icons.key, color: ObsidianTokens.antiqueGold, size: 18),
                  label: const Text(
                    'Use Master Passphrase / Recovery Key',
                    style: TextStyle(color: ObsidianTokens.antiqueGold, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
