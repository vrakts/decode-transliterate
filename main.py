import argparse
import sys

from decode_transliterate import __version__
from decode_transliterate.processor import process_text
from decode_transliterate.transliterator import AUTO, LANG_CODES


def run_gui():

    # Imported here so the CLI works without tkinter / tkinterdnd2.
    from tkinterdnd2 import TkinterDnD

    from decode_transliterate.gui import App

    root = TkinterDnD.Tk()

    App(root)

    root.mainloop()


def run_cli(text: str, lang: str) -> int:

    if text == "-":
        text = sys.stdin.read()

    # Windows consoles default to a legacy code page.
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")

    try:
        result = process_text(text, lang)
    except ValueError as e:
        print(f"error: {e}", file=sys.stderr)
        return 2

    print(result)

    return 0


def main():

    parser = argparse.ArgumentParser(
        description="Decode HTML entities and transliterate text"
    )

    parser.add_argument(
        "--cli",
        metavar="TEXT",
        help="Run in CLI mode with provided text (use - to read from stdin)"
    )

    parser.add_argument(
        "--lang",
        default=AUTO,
        choices=[AUTO] + LANG_CODES,
        help="Language code (default: auto-detect)"
    )

    parser.add_argument(
        "--version",
        action="version",
        version=f"%(prog)s {__version__}"
    )

    args = parser.parse_args()

    if args.cli is not None:
        sys.exit(run_cli(args.cli, args.lang))

    run_gui()


if __name__ == "__main__":
    main()
