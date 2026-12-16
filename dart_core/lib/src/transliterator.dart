import 'tables.g.dart';

const String auto = 'auto';

/// GUI name -> language code.
const Map<String, String> supportedLanguages = {
  'Auto-detect': auto,
  'Russian': 'ru',
  'Ukrainian': 'uk',
  'Greek': 'el',
  'Armenian': 'hy',
};

final List<String> langCodes =
    supportedLanguages.values.where((code) => code != auto).toList();

class UnsupportedLanguageException implements Exception {
  UnsupportedLanguageException(this.code);

  final String code;

  @override
  String toString() => 'Unsupported language code: \'$code\' '
      '(use one of: ${[auto, ...langCodes].join(', ')})';
}

/// Fixes applied before the tables, for characters they map badly.
/// Armenian "և" is mapped to "&" by the original library.
const Map<String, Map<String, String>> _preReplace = {
  'hy': {'և': 'ev'},
};

// Python's \w: letters, numbers and underscore.
final RegExp _word = RegExp(r'[\p{L}\p{N}_]+', unicode: true);
final RegExp _letter = RegExp(r'\p{L}', unicode: true);

final RegExp _greek = RegExp('[\u0370-\u03ff\u1f00-\u1fff]');
final RegExp _armenian = RegExp('[\u0531-\u058f]');
final RegExp _cyrillic = RegExp('[\u0400-\u04ff]');
final RegExp _ukrainianOnly = RegExp('[ґєіїҐЄІЇ]');

/// The language code whose script has the most letters in [text],
/// or null if the text contains none of the supported scripts.
String? detectLanguage(String text) {
  final counts = {
    'el': _greek.allMatches(text).length,
    'hy': _armenian.allMatches(text).length,
    'ru': _cyrillic.allMatches(text).length,
  };

  var lang = 'el';
  for (final entry in counts.entries) {
    if (entry.value > counts[lang]!) lang = entry.key;
  }

  if (counts[lang] == 0) return null;
  if (lang == 'ru' && _ukrainianOnly.hasMatch(text)) return 'uk';
  return lang;
}

String _applyCharTable(String text, Map<String, String> table) {
  if (table.isEmpty) return text;
  final out = StringBuffer();
  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    out.write(table[char] ?? char);
  }
  return out.toString();
}

/// The reversed algorithm of the Python `transliterate` library.
String _translit(String text, String langCode) {
  final tables = languageTables[langCode]!;
  text = _applyCharTable(text, tables.specific);
  for (final rule in tables.replacements) {
    text = text.replaceAll(rule[0], rule[1]);
  }
  return _applyCharTable(text, tables.characters);
}

bool _isUpper(String char) =>
    char.toLowerCase() != char && char.toUpperCase() == char;

String _translitWord(String word, String langCode) {
  final result = _translit(word, langCode);

  // Multi-letter output is title-cased ("Щ" -> "Sch"), which breaks all-caps
  // words: "ЩУКА" -> "SchUKA", "ΘΕΣΣΑΛΟΝΙΚΗ" -> "ThESSALONIKi".
  final letters = word.runes
      .map(String.fromCharCode)
      .where(_letter.hasMatch)
      .toList();
  if (letters.length > 1 && letters.every(_isUpper)) {
    return result.toUpperCase();
  }
  return result;
}

String? _wordLanguage(String word, String cyrillicLang) {
  if (_greek.hasMatch(word)) return 'el';
  if (_armenian.hasMatch(word)) return 'hy';
  if (_cyrillic.hasMatch(word)) return cyrillicLang;
  return null;
}

String _preReplaceText(String text, String langCode) {
  _preReplace[langCode]?.forEach((from, to) => text = text.replaceAll(from, to));
  return text;
}

/// Transliterate [text] to Latin characters.
///
/// [langCode] is one of [langCodes], or [auto] to detect the script of each
/// word (mixed Greek / Cyrillic / Armenian text is supported).
/// Throws [UnsupportedLanguageException] for an unknown language code.
String transliterateText(String text, String langCode) {
  if (langCode != auto && !langCodes.contains(langCode)) {
    throw UnsupportedLanguageException(langCode);
  }

  if (text.isEmpty) return '';

  if (langCode == auto) {
    final cyrillicLang = _ukrainianOnly.hasMatch(text) ? 'uk' : 'ru';
    return text.replaceAllMapped(_word, (m) {
      final word = m.group(0)!;
      final lang = _wordLanguage(word, cyrillicLang);
      if (lang == null) return word;
      return _translitWord(_preReplaceText(word, lang), lang);
    });
  }

  text = _preReplaceText(text, langCode);
  return text.replaceAllMapped(_word, (m) => _translitWord(m.group(0)!, langCode));
}
