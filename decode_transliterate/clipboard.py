def get_clipboard(root) -> str:

    try:
        return root.clipboard_get()
    except Exception:
        return ""


class ClipboardWatcher:
    """
    Polls the clipboard and calls callback(text) when it changes.

    Content already on the clipboard at start-up is ignored, and the
    watcher keeps tracking changes while disabled, so turning it back on
    does not replay old content.
    """

    def __init__(self, root, callback, interval_ms: int = 800, enabled: bool = True):

        self.root = root
        self.callback = callback
        self.interval_ms = interval_ms
        self.enabled = enabled

        self.last_text = get_clipboard(root)
        self._job = None

        self.poll()

    def ignore(self, text: str):
        """Treat text as already seen (e.g. text this app just copied)."""

        self.last_text = text

    def poll(self):

        current = get_clipboard(self.root)

        if current != self.last_text:

            self.last_text = current

            if self.enabled and current.strip():
                self.callback(current)

        self._job = self.root.after(self.interval_ms, self.poll)

    def stop(self):

        if self._job is not None:
            self.root.after_cancel(self._job)
            self._job = None
