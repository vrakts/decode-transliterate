import 'decoder.dart';
import 'transliterator.dart';

/// Decode HTML entities, then transliterate to Latin.
///
/// Throws [UnsupportedLanguageException] for an unknown language code.
String processText(String text, String langCode) {
  if (text.isEmpty) return '';
  return transliterateText(decodeHtmlEntities(text), langCode);
}
