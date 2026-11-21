import 'dart:math';

/// Settings contain only preferences; generated credentials are never persisted here.
class PasswordOptions {
  PasswordOptions({
    this.length = 24,
    this.upper = true,
    this.lower = true,
    this.digits = true,
    this.symbols = true,
    this.excludeAmbiguous = true,
  });
  factory PasswordOptions.fromMap(Map<String, dynamic> value) =>
      PasswordOptions(
        length: (value['length'] as num? ?? 24).toInt().clamp(8, 64),
        upper: value['upper'] as bool? ?? true,
        lower: value['lower'] as bool? ?? true,
        digits: value['digits'] as bool? ?? true,
        symbols: value['symbols'] as bool? ?? true,
        excludeAmbiguous: value['excludeAmbiguous'] as bool? ?? true,
      );
  int length;
  bool upper, lower, digits, symbols, excludeAmbiguous;
  Map<String, dynamic> toMap() => {
    'length': length,
    'upper': upper,
    'lower': lower,
    'digits': digits,
    'symbols': symbols,
    'excludeAmbiguous': excludeAmbiguous,
  };
  List<String> get groups =>
      [
            if (upper) 'ABCDEFGHIJKLMNOPQRSTUVWXYZ',
            if (lower) 'abcdefghijklmnopqrstuvwxyz',
            if (digits) '0123456789',
            if (symbols) '!@#\$%^&*()-_=+[]{}:,.?',
          ]
          .map(
            (v) => excludeAmbiguous ? v.replaceAll(RegExp(r'[0O1Il|]'), '') : v,
          )
          .toList();
  double get entropyBits =>
      groups.isEmpty ? 0 : length * log(groups.join().length) / ln2;
  String generate() {
    final sets = groups;
    if (sets.isEmpty) throw StateError('empty_character_sets');
    final random = Random.secure(), alphabet = sets.join();
    final chars = [
      for (final group in sets) group[random.nextInt(group.length)],
    ];
    while (chars.length < length) {
      chars.add(alphabet[random.nextInt(alphabet.length)]);
    }
    chars.shuffle(random);
    return chars.join();
  }
}
