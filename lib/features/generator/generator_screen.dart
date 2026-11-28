import 'package:flutter/material.dart';
import '../../app/tokens.dart';
import '../../core/crypto/password_generator.dart';
import '../../core/utilities/clipboard_service.dart';
import '../../shared/widgets/obsidian_button.dart';

class GeneratorScreen extends StatefulWidget {
  const GeneratorScreen({super.key});

  @override
  State<GeneratorScreen> createState() => _GeneratorScreenState();
}

class _GeneratorScreenState extends State<GeneratorScreen> {
  bool _isPassphraseMode = false;
  int _length = 18;
  int _wordCount = 4;
  bool _includeUppercase = true;
  bool _includeLowercase = true;
  bool _includeDigits = true;
  bool _includeSymbols = true;
  bool _excludeAmbiguous = false;

  String _generatedValue = '';
  double _entropy = 0;
  String _strengthLabel = '';

  @override
  void initState() {
    super.initState();
    _regenerate();
  }

  void _regenerate() {
    setState(() {
      if (_isPassphraseMode) {
        _generatedValue = PasswordGenerator.generatePassphrase(wordCount: _wordCount);
      } else {
        _generatedValue = PasswordGenerator.generatePassword(
          PasswordGeneratorOptions(
            length: _length,
            includeUppercase: _includeUppercase,
            includeLowercase: _includeLowercase,
            includeDigits: _includeDigits,
            includeSymbols: _includeSymbols,
            excludeAmbiguous: _excludeAmbiguous,
          ),
        );
      }
      _entropy = PasswordGenerator.calculateEntropy(_generatedValue);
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
        title: const Text('Password Generator'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Random Password'), icon: Icon(Icons.password)),
                  ButtonSegment(value: true, label: Text('Passphrase (Words)'), icon: Icon(Icons.menu_book)),
                ],
                selected: {_isPassphraseMode},
                onSelectionChanged: (set) {
                  setState(() {
                    _isPassphraseMode = set.first;
                    _regenerate();
                  });
                },
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: ObsidianTokens.midnight,
                  borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
                  border: Border.all(color: ObsidianTokens.imperialViolet, width: 1.5),
                ),
                child: Column(
                  children: [
                    SelectableText(
                      _generatedValue,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                        fontFamily: 'monospace',
                        color: ObsidianTokens.imperialViolet,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          onPressed: _regenerate,
                          icon: const Icon(Icons.refresh, size: 24, color: ObsidianTokens.platinum),
                          tooltip: 'Generate New',
                        ),
                        const SizedBox(width: 16),
                        ObsidianButton(
                          label: 'Copy Password',
                          icon: Icons.copy,
                          fullWidth: false,
                          onPressed: () {
                            ClipboardService.copyWithAutoClear(
                              _generatedValue,
                              onCleared: () {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Clipboard cleared automatically')),
                                  );
                                }
                              },
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Copied to clipboard (auto-clears in 30s)')),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Strength: $_strengthLabel',
                    style: TextStyle(
                      fontSize: 14,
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
              const SizedBox(height: 32),
              if (!_isPassphraseMode) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Password Length', style: TextStyle(fontWeight: FontWeight.w700, color: ObsidianTokens.platinum)),
                    Text('$_length characters', style: const TextStyle(fontWeight: FontWeight.w800, color: ObsidianTokens.imperialViolet)),
                  ],
                ),
                Slider(
                  value: _length.toDouble(),
                  min: 8,
                  max: 64,
                  divisions: 56,
                  label: '$_length',
                  activeColor: ObsidianTokens.imperialViolet,
                  onChanged: (val) {
                    setState(() {
                      _length = val.toInt();
                      _regenerate();
                    });
                  },
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Uppercase Letters (A-Z)', style: TextStyle(color: ObsidianTokens.platinum, fontWeight: FontWeight.w600)),
                  value: _includeUppercase,
                  activeThumbColor: ObsidianTokens.imperialViolet,
                  onChanged: (val) {
                    setState(() {
                      _includeUppercase = val;
                      _regenerate();
                    });
                  },
                ),
                SwitchListTile(
                  title: const Text('Lowercase Letters (a-z)', style: TextStyle(color: ObsidianTokens.platinum, fontWeight: FontWeight.w600)),
                  value: _includeLowercase,
                  activeThumbColor: ObsidianTokens.imperialViolet,
                  onChanged: (val) {
                    setState(() {
                      _includeLowercase = val;
                      _regenerate();
                    });
                  },
                ),
                SwitchListTile(
                  title: const Text('Digits (0-9)', style: TextStyle(color: ObsidianTokens.platinum, fontWeight: FontWeight.w600)),
                  value: _includeDigits,
                  activeThumbColor: ObsidianTokens.imperialViolet,
                  onChanged: (val) {
                    setState(() {
                      _includeDigits = val;
                      _regenerate();
                    });
                  },
                ),
                SwitchListTile(
                  title: const Text('Special Symbols (!@#\$%)', style: TextStyle(color: ObsidianTokens.platinum, fontWeight: FontWeight.w600)),
                  value: _includeSymbols,
                  activeThumbColor: ObsidianTokens.imperialViolet,
                  onChanged: (val) {
                    setState(() {
                      _includeSymbols = val;
                      _regenerate();
                    });
                  },
                ),
                SwitchListTile(
                  title: const Text('Exclude Ambiguous (1, l, I, 0, O)', style: TextStyle(color: ObsidianTokens.platinum, fontWeight: FontWeight.w600)),
                  value: _excludeAmbiguous,
                  activeThumbColor: ObsidianTokens.imperialViolet,
                  onChanged: (val) {
                    setState(() {
                      _excludeAmbiguous = val;
                      _regenerate();
                    });
                  },
                ),
              ] else ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Word Count', style: TextStyle(fontWeight: FontWeight.w700, color: ObsidianTokens.platinum)),
                    Text('$_wordCount words', style: const TextStyle(fontWeight: FontWeight.w800, color: ObsidianTokens.imperialViolet)),
                  ],
                ),
                Slider(
                  value: _wordCount.toDouble(),
                  min: 3,
                  max: 10,
                  divisions: 7,
                  label: '$_wordCount',
                  activeColor: ObsidianTokens.imperialViolet,
                  onChanged: (val) {
                    setState(() {
                      _wordCount = val.toInt();
                      _regenerate();
                    });
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
