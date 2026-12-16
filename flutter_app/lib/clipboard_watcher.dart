import 'dart:async';

import 'package:flutter/services.dart';

typedef ClipboardReader = Future<String?> Function();

Future<String?> readSystemClipboard() async {
  try {
    return (await Clipboard.getData(Clipboard.kTextPlain))?.text;
  } catch (_) {
    return null;
  }
}

/// Polls the clipboard and calls [onChanged] when its text changes
/// (desktop only: mobile systems and browsers don't allow reading the
/// clipboard in the background).
///
/// Text already on the clipboard at [start] is ignored, and changes are
/// still tracked while [enabled] is false, so turning it back on does not
/// replay old content.
class ClipboardWatcher {
  ClipboardWatcher({
    required this.onChanged,
    ClipboardReader? read,
    this.interval = const Duration(milliseconds: 800),
  }) : _read = read ?? readSystemClipboard;

  final void Function(String text) onChanged;
  final ClipboardReader _read;
  final Duration interval;

  bool enabled = true;

  String _last = '';
  Timer? _timer;
  bool _polling = false;

  Future<void> start() async {
    _last = await _read() ?? '';
    _timer = Timer.periodic(interval, (_) => poll());
  }

  Future<void> poll() async {
    if (_polling) return;
    _polling = true;
    try {
      final current = await _read() ?? '';
      if (current != _last) {
        _last = current;
        if (enabled && current.trim().isNotEmpty) onChanged(current);
      }
    } finally {
      _polling = false;
    }
  }

  /// Treat [text] as already seen (e.g. text this app just copied).
  void ignore(String text) => _last = text;

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
