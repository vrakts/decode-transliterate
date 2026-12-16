/// Decode HTML entities and transliterate text to Latin.
///
/// Port of the Python `decode_transliterate` package; gives the same results
/// (see test/golden.g.json).
library;

export 'src/decoder.dart' show decodeHtmlEntities, unescapeHtml;
export 'src/processor.dart' show processText;
export 'src/transliterator.dart'
    show
        auto,
        langCodes,
        supportedLanguages,
        detectLanguage,
        transliterateText,
        UnsupportedLanguageException;
export 'src/version.dart' show packageVersion;
