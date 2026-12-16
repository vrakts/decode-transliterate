import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Text another app sent to this one (Android: "Share", or "Transliterate"
/// in the text selection menu).
class IncomingText {
  const IncomingText(this.text, {required this.canReplace});

  final String text;

  /// True when the other app lets us replace the selected text with the result.
  final bool canReplace;
}

/// Talks to MainActivity.kt. Does nothing on platforms without it (web).
class IncomingTextChannel {
  IncomingTextChannel({MethodChannel? channel})
    : _channel =
          channel ?? const MethodChannel('decode_transliterate/incoming_text');

  final MethodChannel _channel;

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Calls [onText] for text that started the app and for text that arrives
  /// while it is open.
  Future<void> listen(void Function(IncomingText) onText) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'incomingText') {
        final incoming = _parse(call.arguments);
        if (incoming != null) onText(incoming);
      }
    });

    try {
      final incoming = _parse(
        await _channel.invokeMethod<Object?>('takeIncomingText'),
      );
      if (incoming != null) onText(incoming);
    } on MissingPluginException {
      // Not running on Android.
    }
  }

  /// Sends [text] back to the app that asked, replacing its selected text,
  /// and closes this screen.
  Future<void> replaceText(String text) =>
      _channel.invokeMethod<void>('replaceText', {'text': text});

  void dispose() => _channel.setMethodCallHandler(null);

  static IncomingText? _parse(Object? arguments) {
    if (arguments is! Map) return null;
    final text = arguments['text'];
    if (text is! String) return null;
    return IncomingText(text, canReplace: arguments['canReplace'] == true);
  }
}
