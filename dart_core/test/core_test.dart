import 'dart:convert';
import 'dart:io';

import 'package:decode_transliterate_core/decode_transliterate_core.dart';
import 'package:test/test.dart';

void main() {
  group('same results as the Python version', () {
    final golden = jsonDecode(File('test/golden.g.json').readAsStringSync())
        as List<dynamic>;

    for (final item in golden.cast<Map<String, dynamic>>()) {
      test('${item['lang']}: ${item['input']}', () {
        expect(processText(item['input'] as String, item['lang'] as String),
            item['output']);
      });
    }
  });

  test('all-caps words stay in caps', () {
    expect(transliterateText('ΘΕΣΣΑΛΟΝΙΚΗ', 'el'), 'THESSALONIKI');
    expect(transliterateText('ЩУКА Щука', 'ru'), 'SCHUKA Schuka');
  });

  test('double-escaped entities', () {
    expect(processText('&amp;#1055;&amp;#1088;', 'ru'), 'Pr');
  });

  test('unknown language throws', () {
    expect(() => processText('Привет', 'xx'),
        throwsA(isA<UnsupportedLanguageException>()));
  });

  test('detectLanguage', () {
    expect(detectLanguage('Привет'), 'ru');
    expect(detectLanguage('Привіт'), 'uk');
    expect(detectLanguage('Καλημέρα'), 'el');
    expect(detectLanguage('Բարև'), 'hy');
    expect(detectLanguage('Hello'), isNull);
  });

  test('astral characters survive', () {
    expect(processText('Привет 😀 &#128512;', 'auto'), 'Privet 😀 😀');
  });
}
