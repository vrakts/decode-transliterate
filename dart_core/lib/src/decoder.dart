import 'entities.g.dart';

/// Entities may be escaped more than once (e.g. "&amp;#1055;" after a page
/// passes through Google Translate). Unescape until the text stops changing.
const int maxDecodePasses = 5;

final RegExp _charref = RegExp(
  r'&(#[0-9]+;?|#[xX][0-9a-fA-F]+;?|[^\t\n\f <&#;]{1,32};?)',
  unicode: true,
);

/// Space-like characters that break searches/comparisons in other systems.
final RegExp _spaceChars = RegExp('[\u00a0\u2007\u202f]');

/// Invisible characters that carry no meaning in plain text.
final RegExp _invisibleChars = RegExp('[\u200b\u2060\ufeff]');

/// Port of Python's `html.unescape`.
String unescapeHtml(String text) {
  if (!text.contains('&')) return text;
  return text.replaceAllMapped(_charref, (m) => _replaceCharref(m.group(1)!));
}

String _replaceCharref(String s) {
  if (s.startsWith('#')) {
    final hex = s.length > 1 && (s[1] == 'x' || s[1] == 'X');
    var digits = s.substring(hex ? 2 : 1);
    if (digits.endsWith(';')) digits = digits.substring(0, digits.length - 1);

    final num = BigInt.parse(digits, radix: hex ? 16 : 10);
    if (num > BigInt.from(0x10FFFF)) return '\uFFFD';

    final code = num.toInt();
    final replacement = invalidCharrefs[code];
    if (replacement != null) return replacement;
    if (code >= 0xD800 && code <= 0xDFFF) return '\uFFFD';
    if (invalidCodepoints.contains(code)) return '';
    return String.fromCharCode(code);
  }

  final named = html5Entities[s];
  if (named != null) return named;

  // Longest matching name, as defined by the HTML5 standard ("&notit;" -> "¬it;").
  final chars = s.runes.toList();
  for (var x = chars.length - 1; x > 1; x--) {
    final prefix = String.fromCharCodes(chars.sublist(0, x));
    final value = html5Entities[prefix];
    if (value != null) {
      return value + String.fromCharCodes(chars.sublist(x));
    }
  }
  return '&$s';
}

/// Decode HTML entities into normal characters.
///
/// Handles double-escaped entities and replaces non-breaking spaces
/// with regular spaces.
String decodeHtmlEntities(String text) {
  for (var i = 0; i < maxDecodePasses; i++) {
    final decoded = unescapeHtml(text);
    if (decoded == text) break;
    text = decoded;
  }

  return text.replaceAll(_spaceChars, ' ').replaceAll(_invisibleChars, '');
}
