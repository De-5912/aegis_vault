import 'dart:math';

class PasswordGeneratorOptions {
  final int length;
  final bool includeUppercase;
  final bool includeLowercase;
  final bool includeDigits;
  final bool includeSymbols;
  final bool excludeAmbiguous;

  const PasswordGeneratorOptions({
    this.length = 16,
    this.includeUppercase = true,
    this.includeLowercase = true,
    this.includeDigits = true,
    this.includeSymbols = true,
    this.excludeAmbiguous = false,
  });

  PasswordGeneratorOptions copyWith({
    int? length,
    bool? includeUppercase,
    bool? includeLowercase,
    bool? includeDigits,
    bool? includeSymbols,
    bool? excludeAmbiguous,
  }) {
    return PasswordGeneratorOptions(
      length: length ?? this.length,
      includeUppercase: includeUppercase ?? this.includeUppercase,
      includeLowercase: includeLowercase ?? this.includeLowercase,
      includeDigits: includeDigits ?? this.includeDigits,
      includeSymbols: includeSymbols ?? this.includeSymbols,
      excludeAmbiguous: excludeAmbiguous ?? this.excludeAmbiguous,
    );
  }
}

class PasswordGenerator {
  static final Random _random = Random.secure();

  static const String _lowercase = 'abcdefghijklmnopqrstuvwxyz';
  static const String _uppercase = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const String _digits = '0123456789';
  static const String _symbols = '!@#\$%^&*()_+-=[]{}|;:,.<>?';
  static const String _ambiguous = 'l1Io0O';

  static final List<String> _dicewareWords = [
    'aegis',
    'vault',
    'cipher',
    'crypto',
    'shield',
    'fortress',
    'matrix',
    'anchor',
    'beacon',
    'boulder',
    'bridge',
    'castle',
    'cobalt',
    'crystal',
    'dragon',
    'falcon',
    'glacier',
    'granite',
    'harbor',
    'island',
    'jupiter',
    'knight',
    'legend',
    'meteor',
    'nebula',
    'obsidian',
    'ocean',
    'oracle',
    'panther',
    'phantom',
    'phoenix',
    'pyramid',
    'quantum',
    'runner',
    'shadow',
    'silver',
    'solstice',
    'spectre',
    'summit',
    'titan',
    'trident',
    'tundra',
    'valiant',
    'vanguard',
    'vector',
    'velocity',
    'vortex',
    'zenith',
    'alpha',
    'bravo',
    'charlie',
    'delta',
    'echo',
    'foxtrot',
    'golf',
    'hotel',
    'india',
    'juliet',
    'kilo',
    'lima',
    'mike',
    'november',
    'oscar',
    'papa',
    'quebec',
    'romeo',
    'sierra',
    'tango',
    'uniform',
    'victor',
    'whiskey',
    'xray',
    'yankee',
    'zulu',
    'aspen',
    'breeze',
    'canyon',
    'dune',
    'ember',
    'forest',
    'grove',
    'haven',
    'horizon',
    'lagoon',
    'meadow',
    'oasis',
    'pine',
    'river',
  ];

  static String generatePassword(PasswordGeneratorOptions options) {
    String pool = '';

    if (options.includeLowercase) pool += _lowercase;
    if (options.includeUppercase) pool += _uppercase;
    if (options.includeDigits) pool += _digits;
    if (options.includeSymbols) pool += _symbols;

    if (pool.isEmpty || options.length < 8 || options.length > 256) {
      throw ArgumentError('Choose a character group and 8–256 characters');
    }

    if (options.excludeAmbiguous) {
      for (final char in _ambiguous.split('')) {
        pool = pool.replaceAll(char, '');
      }
    }

    final passwordChars = <String>[];

    // Ensure at least one character from each selected set is included
    if (options.includeLowercase) {
      String sub = _lowercase;
      if (options.excludeAmbiguous) sub = _removeChars(sub, _ambiguous);
      if (sub.isNotEmpty) passwordChars.add(sub[_random.nextInt(sub.length)]);
    }
    if (options.includeUppercase) {
      String sub = _uppercase;
      if (options.excludeAmbiguous) sub = _removeChars(sub, _ambiguous);
      if (sub.isNotEmpty) passwordChars.add(sub[_random.nextInt(sub.length)]);
    }
    if (options.includeDigits) {
      String sub = _digits;
      if (options.excludeAmbiguous) sub = _removeChars(sub, _ambiguous);
      if (sub.isNotEmpty) passwordChars.add(sub[_random.nextInt(sub.length)]);
    }
    if (options.includeSymbols) {
      String sub = _symbols;
      if (options.excludeAmbiguous) sub = _removeChars(sub, _ambiguous);
      if (sub.isNotEmpty) passwordChars.add(sub[_random.nextInt(sub.length)]);
    }

    while (passwordChars.length < options.length) {
      passwordChars.add(pool[_random.nextInt(pool.length)]);
    }

    // Shuffle using Fisher-Yates and secure random
    passwordChars.shuffle(_random);
    return passwordChars.take(options.length).join('');
  }

  static double phraseBits(int count) =>
      count * log(_dicewareWords.length) / ln2;

  static String generatePassphrase({
    int wordCount = 14,
    String separator = '-',
  }) {
    final words = <String>[];
    for (int i = 0; i < wordCount; i++) {
      words.add(_dicewareWords[_random.nextInt(_dicewareWords.length)]);
    }
    return words.join(separator);
  }

  static String _removeChars(String input, String toRemove) {
    String result = input;
    for (final char in toRemove.split('')) {
      result = result.replaceAll(char, '');
    }
    return result;
  }

  /// Estimate entropy in bits
  static double calculateEntropy(String password) {
    if (password.isEmpty) return 0.0;
    int poolSize = 0;
    if (RegExp(r'[a-z]').hasMatch(password)) poolSize += 26;
    if (RegExp(r'[A-Z]').hasMatch(password)) poolSize += 26;
    if (RegExp(r'[0-9]').hasMatch(password)) poolSize += 10;
    if (RegExp(r'[^a-zA-Z0-9]').hasMatch(password)) poolSize += 32;

    if (poolSize == 0) poolSize = 26;
    return (password.length * (log(poolSize) / log(2)));
  }

  static String getStrengthLabel(double entropy) {
    if (entropy < 28) return 'Very Weak';
    if (entropy < 36) return 'Weak';
    if (entropy < 60) return 'Moderate';
    if (entropy < 128) return 'Strong';
    return 'Very Strong';
  }
}
