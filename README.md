# Decode Transliterate

**Web app:** https://vrakts.github.io/decode-transliterate/ (installable, works offline; a copy to host yourself is in the releases)  
**Windows:** portable zip in the [releases](https://github.com/vrakts/decode-transliterate/releases) (or the *decode-transliterate-windows* artifact of the CI runs)  
**Android:** APK in the [releases](https://github.com/vrakts/decode-transliterate/releases) (or the *decode-transliterate-apk* artifact of the CI runs)

Initially created for a custom-made ERP system that failed to correctly register the orders made from the website when customers used Google's Translate for the whole page to Russian

Small Python tool that:

• Decodes HTML entities  
• Transliterates text to Latin

## New in v1.1.0

• Drag & Drop text  
• Clipboard paste button  
• Multi language transliteration  

## New in v1.2.0

• Clipboard monitoring for auto paste procedures  
• Shortcuts (ESC to clear text fields, CTRL+Q to exit)  
• Menu added for about and exit  

## New in v1.3.0

• Auto-detect language (also for mixed Greek / Cyrillic / Armenian text)  
• Correct capitalization of all-caps words (ΘΕΣΣΑΛΟΝΙΚΗ → THESSALONIKI)  
• Double-escaped entities (&amp;amp;#1055;) and non-breaking spaces are decoded  
• Multi-line input, read-only result, resizable window  
• Clipboard watcher can be turned off, ignores the app's own copies and the clipboard content at start-up  
• CLI works without tkinter, reads from stdin and validates the language code  

## New in v1.3.1

• Releases include the web app as a zip, to host on your own server  

---

## Install

pip install -r requirements.txt

---

## Run GUI

python main.py

## Run CLI

python main.py --cli "&#1055&#1088&#1080&#1074&#1077&#1090"

Options:

• `--lang auto|ru|uk|el|hy` (default: auto)  
• `--cli -` reads the text from standard input  

## Run tests

pip install -r requirements-dev.txt  
python -m pytest

---

## Build EXE

pip install pyinstaller
pyinstaller --onefile --windowed main.py

---

---

## Flutter / Dart version

The same tool is being ported to Dart / Flutter, so one codebase can build a
web app (PWA), an Android app and a Windows exe:

• `dart_core/` — the decode / transliterate logic in pure Dart, plus a CLI.
  It gives the same results as the Python version (checked by its tests).  
• `flutter_app/` — the Flutter app: web (PWA), Android (with "Share" and
  the text selection menu of other apps) and Windows (with the clipboard
  watcher).  
• `tool/generate_dart_tables.py` — regenerates the Dart tables and test
  cases from the Python version. CI fails if they are out of date.

See the README in each folder for how to run and build.

### Making a release

1. Set the new version in `dart_core/lib/src/version.dart`,
   `dart_core/pubspec.yaml`, `flutter_app/pubspec.yaml` (also raise the number
   after `+`) and `decode_transliterate/__init__.py`, and merge it to `main`.
2. Actions → CI → **Run workflow** on `main`, and type the version (e.g.
   `1.3.1`). Leave it empty to only run the tests and builds.

CI checks that the versions agree, runs the tests, builds everything and then
creates the tag and the release with the Android APK, the Windows zip and the
web zip. If anything fails, nothing is released. Pushing a tag
(`git push origin v1.3.1`) does the same. For a release published by hand on
GitHub, CI attaches the files to it.

---

## Test cyrillic word

&#1055&#1088&#1080&#1074&#1077&#1090