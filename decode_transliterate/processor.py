from .decoder import decode_html_entities
from .transliterator import transliterate_text


def process_text(text: str, lang: str) -> str:
    """
    Decode HTML entities, then transliterate to Latin.
    Raises ValueError for an unknown language code.
    """

    if not text:
        return ""

    decoded = decode_html_entities(text)

    return transliterate_text(decoded, lang)
