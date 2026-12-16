import pytest

from decode_transliterate.decoder import decode_html_entities
from decode_transliterate.processor import process_text
from decode_transliterate.transliterator import detect_language, transliterate_text


def test_entities_without_semicolon():
    assert process_text("&#1055&#1088&#1080&#1074&#1077&#1090", "ru") == "Privet"


def test_hex_entities():
    assert process_text("&#x41f;&#x440;", "ru") == "Pr"


def test_double_escaped_entities():
    assert process_text("&amp;#1055;&amp;#1088;", "ru") == "Pr"


def test_nbsp_becomes_space():
    assert decode_html_entities("a&nbsp;b\u00a0c\u202fd") == "a b c d"


def test_invisible_chars_removed():
    assert decode_html_entities("a\u200bb\ufeff") == "ab"


def test_decode_rejects_non_string():
    with pytest.raises(TypeError):
        decode_html_entities(None)


@pytest.mark.parametrize("text, lang, expected", [
    ("ΘΕΣΣΑΛΟΝΙΚΗ", "el", "THESSALONIKI"),
    ("Θεσσαλονίκη", "el", "Thessaloniki"),
    ("ЩУКА Щука", "ru", "SCHUKA Schuka"),
    ("ул. ЛЕНИНА 5", "ru", "ul. LENINA 5"),
    ("Привіт Їжак", "uk", "Pryvit Yizhak"),
])
def test_case_is_kept(text, lang, expected):
    assert transliterate_text(text, lang) == expected


def test_armenian_ev_ligature():
    assert transliterate_text("Բարև", "hy") == "Barev"


def test_multiline_kept():
    assert process_text("Привет\nМир", "ru") == "Privet\nMir"


def test_unknown_language_raises():
    with pytest.raises(ValueError):
        process_text("Привет", "xx")


@pytest.mark.parametrize("text, expected", [
    ("Привет", "ru"),
    ("Привіт", "uk"),
    ("Καλημέρα", "el"),
    ("Բարև", "hy"),
    ("Hello", None),
])
def test_detect_language(text, expected):
    assert detect_language(text) == expected


def test_auto_handles_mixed_scripts():
    assert process_text("Москва Αθήνα Yerevan", "auto") == "Moskva Athina Yerevan"
