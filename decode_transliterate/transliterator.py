import re

from transliterate import translit


AUTO = "auto"

# GUI name -> language code
SUPPORTED_LANGS = {
    "Auto-detect": AUTO,
    "Russian": "ru",
    "Ukrainian": "uk",
    "Greek": "el",
    "Armenian": "hy",
}

LANG_CODES = [code for code in SUPPORTED_LANGS.values() if code != AUTO]

# Fixes applied before the library runs, for characters it maps badly.
# Armenian "և" is mapped to "&" by the library.
_PRE_REPLACE = {
    "hy": {"և": "ev"},
}

_WORD = re.compile(r"\w+")

_GREEK = re.compile("[\u0370-\u03ff\u1f00-\u1fff]")
_ARMENIAN = re.compile("[\u0531-\u058f]")
_CYRILLIC = re.compile("[\u0400-\u04ff]")
_UKRAINIAN_ONLY = re.compile("[ґєіїҐЄІЇ]")


def detect_language(text: str):
    """
    Return the language code whose script has the most letters in text,
    or None if the text contains none of the supported scripts.
    """

    counts = {
        "el": len(_GREEK.findall(text)),
        "hy": len(_ARMENIAN.findall(text)),
        "ru": len(_CYRILLIC.findall(text)),
    }

    lang, count = max(counts.items(), key=lambda item: item[1])

    if count == 0:
        return None

    if lang == "ru" and _UKRAINIAN_ONLY.search(text):
        return "uk"

    return lang


def _translit_word(word: str, lang_code: str) -> str:

    result = translit(word, lang_code, reversed=True)

    # The library title-cases multi-letter output ("Щ" -> "Sch"), which
    # breaks all-caps words: "ЩУКА" -> "SchUKA", "ΘΕΣΣΑΛΟΝΙΚΗ" -> "ThESSALONIKi".
    letters = [c for c in word if c.isalpha()]
    if len(letters) > 1 and all(c.isupper() for c in letters):
        return result.upper()

    return result


def _word_language(word: str, cyrillic_lang: str):
    if _GREEK.search(word):
        return "el"
    if _ARMENIAN.search(word):
        return "hy"
    if _CYRILLIC.search(word):
        return cyrillic_lang
    return None


def transliterate_text(text: str, lang_code: str) -> str:
    """
    Transliterate text to Latin characters.

    lang_code is one of LANG_CODES, or AUTO to detect the script of
    each word (mixed Greek / Cyrillic / Armenian text is supported).
    Raises ValueError for an unknown language code.
    """

    if lang_code != AUTO and lang_code not in LANG_CODES:
        raise ValueError(
            f"Unsupported language code: {lang_code!r} "
            f"(use one of: {', '.join([AUTO] + LANG_CODES)})"
        )

    if not text:
        return ""

    if lang_code == AUTO:
        cyrillic_lang = "uk" if _UKRAINIAN_ONLY.search(text) else "ru"

        def replace(match):
            word = match.group(0)
            lang = _word_language(word, cyrillic_lang)
            if lang is None:
                return word
            return _translit_word(_pre_replace(word, lang), lang)

        return _WORD.sub(replace, text)

    text = _pre_replace(text, lang_code)

    return _WORD.sub(
        lambda match: _translit_word(match.group(0), lang_code),
        text
    )


def _pre_replace(text: str, lang_code: str) -> str:
    for old, new in _PRE_REPLACE.get(lang_code, {}).items():
        text = text.replace(old, new)
    return text
