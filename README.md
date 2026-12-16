# Decode Transliterate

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

## Test cyrillic word

&#1055&#1088&#1080&#1074&#1077&#1090