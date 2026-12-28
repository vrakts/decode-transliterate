"""Check that the version is the same everywhere.

    python tool/check_version.py            the four files agree
    python tool/check_version.py v1.3.1     ... and are this version
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

FILES = {
    "dart_core/lib/src/version.dart": r"packageVersion = '([^']+)'",
    "dart_core/pubspec.yaml": r"^version: ([^+\s]+)",
    "flutter_app/pubspec.yaml": r"^version: ([^+\s]+)",
    "decode_transliterate/__init__.py": r'__version__ = "([^"]+)"',
}


def main(requested=""):
    found = {}
    for name, pattern in FILES.items():
        match = re.search(pattern, (ROOT / name).read_text(encoding="utf-8"), re.M)
        found[name] = match.group(1) if match else "not found"
        print(f"{found[name]:<12}{name}")

    versions = set(found.values())
    if len(versions) != 1 or "not found" in versions:
        return "The versions do not agree."
    if requested and requested.removeprefix("v") != versions.pop():
        return f"The requested version is {requested}: update the files first."
    return None


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:2]))
