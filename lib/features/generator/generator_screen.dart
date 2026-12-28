import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/crypto/password_generator.dart';
import '../../shared/widgets/common.dart';

class GeneratorScreen extends StatefulWidget {
  const GeneratorScreen({super.key});
  @override
  State<GeneratorScreen> createState() => _Generator();
}

class _Generator extends State<GeneratorScreen> {
  bool phrase = false;
  int words = 14, length = 22;
  final options = [true, true, true, true, false];
  late String value;
  @override
  void initState() {
    super.initState();
    generate();
  }

  void generate() {
    value = phrase
        ? PasswordGenerator.generatePassphrase(wordCount: words)
        : PasswordGenerator.generatePassword(
            PasswordGeneratorOptions(
              length: length,
              includeUppercase: options[0],
              includeLowercase: options[1],
              includeDigits: options[2],
              includeSymbols: options[3],
              excludeAmbiguous: options[4],
            ),
          );
  }

  @override
  Widget build(BuildContext context) {
    const labels = [
      'Uppercase',
      'Lowercase',
      'Digits',
      'Symbols',
      'Exclude ambiguous characters',
    ];
    final bits = phrase
        ? PasswordGenerator.phraseBits(words)
        : PasswordGenerator.calculateEntropy(value);
    return Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 10,
                children: [
                  for (final mode in [false, true])
                    ChoiceChip(
                      label: Text(mode ? 'Passphrase' : 'Password'),
                      selected: mode == phrase,
                      onSelected: (_) => setState(() {
                        phrase = mode;
                        generate();
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              const Divider(),
              SecretRow('Generated ${phrase ? 'phrase' : 'password'}', value),
              Text(
                '${PasswordGenerator.getStrengthLabel(bits)} · ${phrase ? 'random word selection' : 'estimated from length and character groups'}',
                style: caption,
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => setState(generate),
                icon: const Icon(Icons.refresh),
                label: const Text('Generate another'),
              ),
              const SizedBox(height: 26),
              Text(
                phrase ? '$words words' : '$length characters',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Slider(
                value: (phrase ? words : length).toDouble(),
                min: phrase ? 10 : 8,
                max: phrase ? 24 : 64,
                divisions: phrase ? 14 : 56,
                onChanged: (v) => setState(() {
                  if (phrase) {
                    words = v.round();
                  } else {
                    length = v.round();
                  }
                  generate();
                }),
              ),
              if (!phrase)
                for (var i = 0; i < labels.length; i++)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(labels[i]),
                    value: options[i],
                    onChanged:
                        i < 4 &&
                            options[i] &&
                            options.take(4).where((e) => e).length == 1
                        ? null
                        : (v) => setState(() {
                            options[i] = v;
                            generate();
                          }),
                  ),
              const SizedBox(height: 12),
              const Text(
                'Copy before leaving this screen. Generated values are never saved automatically.',
                style: caption,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
