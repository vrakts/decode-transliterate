import sys
import tkinter as tk
from tkinter import ttk, messagebox

from tkinterdnd2 import DND_TEXT

from . import __version__
from .decoder import decode_html_entities
from .processor import process_text
from .clipboard import get_clipboard, ClipboardWatcher
from .transliterator import SUPPORTED_LANGS, AUTO, detect_language


# Windows virtual-key code for Q: works with any keyboard layout (e.g. Greek).
_VK_Q = 81


class App:

    def __init__(self, root):

        self.root = root
        root.title("Decode & Transliterate")
        root.minsize(420, 260)

        # GUI language selection (name, not code)
        self.lang_var = tk.StringVar(value="Auto-detect")
        self.watch_var = tk.BooleanVar(value=True)
        self.status_var = tk.StringVar()

        self.build_ui()

        self.bind_shortcuts()

        # start clipboard watcher
        self.clipboard_watcher = ClipboardWatcher(
            root,
            self.clipboard_changed,
            enabled=self.watch_var.get()
        )

        root.protocol("WM_DELETE_WINDOW", self.quit)

    # ---------------- UI ---------------- #

    def build_ui(self):

        self.build_menu()

        self.root.columnconfigure(0, weight=1)
        self.root.rowconfigure(0, weight=1)

        frame = ttk.Frame(self.root, padding=10)
        frame.grid(sticky="nsew")
        frame.columnconfigure(1, weight=1)
        frame.rowconfigure(0, weight=1)
        frame.rowconfigure(2, weight=1)

        # INPUT (multi-line: addresses are often pasted on several lines)
        ttk.Label(frame, text="Input").grid(row=0, column=0, sticky="nw", padx=(0, 8))

        self.input = tk.Text(frame, height=5, width=60, wrap="word", undo=True)
        self.input.grid(row=0, column=1, sticky="nsew")
        self.input.bind("<<Modified>>", self.input_modified)

        # drag & drop
        self.input.drop_target_register(DND_TEXT)
        self.input.dnd_bind("<<Drop>>", self.drop)

        # LANGUAGE SELECT + CLIPBOARD WATCH
        options = ttk.Frame(frame)
        options.grid(row=1, column=1, sticky="ew", pady=6)

        ttk.Label(frame, text="Language").grid(row=1, column=0, sticky="w")

        self.lang_menu = ttk.Combobox(
            options,
            textvariable=self.lang_var,
            values=list(SUPPORTED_LANGS.keys()),
            state="readonly"
        )
        self.lang_menu.grid(row=0, column=0, sticky="w")
        self.lang_menu.bind("<<ComboboxSelected>>", self.change_lang)

        ttk.Checkbutton(
            options,
            text="Watch clipboard",
            variable=self.watch_var,
            command=self.toggle_watch
        ).grid(row=0, column=1, sticky="w", padx=(12, 0))

        # RESULT (read-only)
        ttk.Label(frame, text="Result").grid(row=2, column=0, sticky="nw", padx=(0, 8))

        self.result = tk.Text(frame, height=5, width=60, wrap="word", state="disabled")
        self.result.grid(row=2, column=1, sticky="nsew")

        # BUTTONS
        btn_frame = ttk.Frame(frame)
        btn_frame.grid(row=3, column=1, sticky="w", pady=(6, 0))

        ttk.Button(
            btn_frame,
            text="Paste Clipboard",
            command=self.paste_clipboard
        ).grid(row=0, column=0)

        ttk.Button(
            btn_frame,
            text="Copy Result",
            command=self.copy
        ).grid(row=0, column=1)

        ttk.Button(
            btn_frame,
            text="Clear",
            command=self.clear_fields
        ).grid(row=0, column=2)

        # STATUS
        ttk.Label(frame, textvariable=self.status_var, foreground="gray").grid(
            row=4, column=0, columnspan=2, sticky="w", pady=(6, 0)
        )

    # ---------------- MENU ---------------- #

    def build_menu(self):

        menu = tk.Menu(self.root)

        help_menu = tk.Menu(menu, tearoff=0)

        help_menu.add_command(
            label="About",
            command=self.show_about
        )

        help_menu.add_separator()

        help_menu.add_command(
            label="Quit",
            accelerator="Ctrl+Q",
            command=self.quit
        )

        menu.add_cascade(label="Help", menu=help_menu)

        self.root.config(menu=menu)

    # ---------------- SHORTCUTS ---------------- #

    def bind_shortcuts(self):

        self.root.bind("<Escape>", lambda e: self.clear_fields())

        # Not "<Control-q>": that misses Caps Lock and non-Latin layouts.
        self.root.bind("<Control-KeyPress>", self.control_key)

    def control_key(self, event):

        is_q = event.keysym.lower() == "q" or (
            sys.platform == "win32" and event.keycode == _VK_Q
        )

        if is_q:
            self.quit()
            return "break"

    # ---------------- ABOUT ---------------- #

    def show_about(self):

        messagebox.showinfo(
            "About",
            "Decode Transliterate\n\n"
            f"Version: {__version__}\n\n"
            "Features:\n"
            "• HTML entity decoding\n"
            "• Multi-language transliteration (auto-detect)\n"
            "• Drag & drop text\n"
            "• Clipboard watcher\n"
            "• CLI support\n\n"
            "GUI usage:\n"
            "• Enter text in the input field\n"
            "• Select a language, or leave it on Auto-detect\n"
            "• See the transliterated result in the output field\n\n"
            "Shortcuts:\n"
            "• ESC clears the fields, CTRL+Q quits\n\n"
            "Command line usage:\n"
            "• Run with --cli \"text\" to process text directly from the command line\n"
            "• Use --cli - to read the text from standard input\n"
        )

    # ---------------- LANGUAGE ---------------- #

    def change_lang(self, event):

        self.update()

    # ---------------- INPUT ---------------- #

    def get_input(self) -> str:

        # Text always ends with a newline it adds itself.
        return self.input.get("1.0", "end-1c")

    def set_input(self, text: str):

        self.input.delete("1.0", tk.END)
        self.input.insert("1.0", text)

    def input_modified(self, event):

        if self.input.edit_modified():
            self.input.edit_modified(False)
            self.update()

    # ---------------- UPDATE ---------------- #

    def update(self, *_):

        text = self.get_input()

        # convert language name -> code
        lang_name = self.lang_var.get()
        lang_code = SUPPORTED_LANGS.get(lang_name, AUTO)

        try:
            result = process_text(text, lang_code)
        except ValueError as e:
            result = ""
            self.status_var.set(str(e))
        else:
            self.status_var.set(self.status_for(text, lang_code))

        self.result.config(state="normal")
        self.result.delete("1.0", tk.END)
        self.result.insert(tk.END, result)
        self.result.config(state="disabled")

    def status_for(self, text: str, lang_code: str) -> str:

        if not text.strip():
            return ""

        detected = detect_language(decode_html_entities(text))
        names = {code: name for name, code in SUPPORTED_LANGS.items()}

        if detected is None:
            return "No Greek, Cyrillic or Armenian text found"

        if lang_code == AUTO:
            return f"Detected: {names[detected]}"

        same_script = detected == lang_code or {detected, lang_code} == {"ru", "uk"}
        if not same_script:
            return (
                f"Text looks like {names[detected]}, "
                f"but {names[lang_code]} is selected"
            )

        return ""

    # ---------------- CLIPBOARD ---------------- #

    def paste_clipboard(self):

        self.set_input(get_clipboard(self.root))

    def clipboard_changed(self, text):

        # A copy made inside this window (e.g. part of the input) is not
        # new text to process: don't overwrite what the user is editing.
        if self.root.focus_displayof() is not None:
            return

        self.set_input(text)

    def toggle_watch(self):

        self.clipboard_watcher.enabled = self.watch_var.get()

    # ---------------- COPY RESULT ---------------- #

    def copy(self):

        text = self.result.get("1.0", "end-1c")

        self.root.clipboard_clear()
        self.root.clipboard_append(text)

        # don't feed our own result back into the input
        self.clipboard_watcher.ignore(text)

    # ---------------- CLEAR ---------------- #

    def clear_fields(self):

        self.set_input("")

    # ---------------- DRAG DROP ---------------- #

    def drop(self, event):

        self.set_input(event.data)

    # ---------------- QUIT ---------------- #

    def quit(self):

        self.clipboard_watcher.stop()
        self.root.destroy()
