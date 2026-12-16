import html
import re


# Entities may be escaped more than once (e.g. "&amp;#1055;" after a page
# passes through Google Translate). Unescape until the text stops changing,
# with an upper bound so a pathological input can't loop for long.
MAX_DECODE_PASSES = 5

# Space-like characters that break searches/comparisons in other systems.
_SPACE_CHARS = re.compile("[\u00a0\u2007\u202f]")

# Invisible characters that carry no meaning in plain text.
_INVISIBLE_CHARS = re.compile("[\u200b\u2060\ufeff]")


def decode_html_entities(text: str) -> str:
    """
    Decode HTML entities into normal characters.

    Handles double-escaped entities and replaces non-breaking spaces
    with regular spaces.
    """

    if not isinstance(text, str):
        raise TypeError("Input must be a string")

    for _ in range(MAX_DECODE_PASSES):
        decoded = html.unescape(text)
        if decoded == text:
            break
        text = decoded

    text = _SPACE_CHARS.sub(" ", text)
    text = _INVISIBLE_CHARS.sub("", text)

    return text
