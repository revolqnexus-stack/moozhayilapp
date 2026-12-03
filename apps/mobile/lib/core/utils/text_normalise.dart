/// Text clean-up applied before saving customer-entered names and places.
abstract final class TextNormalise {
  static const _lowerWords = {'of', 'and', 'the', 'near', 'opp', 'po'};

  /// "  eathen   baby " → "Eathen Baby".
  static String titleCase(String value) {
    final words = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    return [
      for (var i = 0; i < words.length; i++)
        i > 0 && _lowerWords.contains(words[i].toLowerCase())
            ? words[i].toLowerCase()
            : words[i][0].toUpperCase() + words[i].substring(1).toLowerCase(),
    ].join(' ');
  }

  /// Collapses whitespace and trims (for street lines, where case is kept).
  static String tidy(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// "pala,kottayam" → (city: "Pala", district: "Kottayam").
  static ({String city, String? district}) cityAndDistrict(
    String city, {
    String? district,
  }) {
    final parts = city
        .split(',')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    final cityPart = parts.isEmpty ? city : parts.first;
    final explicit = district?.trim();
    final districtPart = (explicit != null && explicit.isNotEmpty)
        ? explicit
        : (parts.length > 1 ? parts[1] : null);
    return (
      city: titleCase(cityPart),
      district: districtPart == null ? null : titleCase(districtPart),
    );
  }

  /// Rejects keyboard-mash names: needs 3+ letters, a vowel, and not a
  /// single repeated character ("hj", "uvu", "aaaa", "qwrt").
  static bool looksLikeRealName(String value) {
    final letters = value.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    if (letters.length < 3) return false;
    if (!RegExp(r'[aeiouy]').hasMatch(letters)) return false;
    if (RegExp(r'^(.)\1+$').hasMatch(letters)) return false;
    // A short palindrome-ish 3-letter mash like "uvu" / "xyx".
    if (letters.length == 3 && letters[0] == letters[2]) return false;
    return true;
  }
}
