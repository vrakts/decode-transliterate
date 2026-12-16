import 'dart:ui' show AppExitType;

import 'package:decode_transliterate_core/decode_transliterate_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'clipboard_watcher.dart';
import 'incoming_text.dart';

bool get _isDesktop =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS);

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.incomingTextChannel,
    this.readClipboard,
    this.desktop,
  });

  /// Text sent from other apps (Android). Created when not given.
  final IncomingTextChannel? incomingTextChannel;

  /// Clipboard access for the desktop clipboard watcher (tests replace it).
  final ClipboardReader? readClipboard;

  /// Desktop features (clipboard watcher, Ctrl+Q). Defaults to the platform.
  final bool? desktop;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _input = TextEditingController();
  String _langCode = auto;
  String _result = '';
  String _status = '';

  late final IncomingTextChannel? _incoming =
      widget.incomingTextChannel ??
      (IncomingTextChannel.isSupported ? IncomingTextChannel() : null);

  /// True while the text came from another app's selection menu and the
  /// result can be sent back to replace it.
  bool _canReplace = false;

  late final bool _desktop = widget.desktop ?? _isDesktop;

  /// Desktop: new clipboard text replaces the input (as in the Python app).
  ClipboardWatcher? _watcher;
  bool _watchClipboard = true;

  late final AppLifecycleListener _lifecycle;
  bool _windowFocused = true;

  static final Map<String, String> _langNames = {
    for (final entry in supportedLanguages.entries) entry.value: entry.key,
  };

  @override
  void initState() {
    super.initState();
    _input.addListener(_update);
    _incoming?.listen(_receive);

    // On desktop the app is "inactive" while another window has the focus
    // and "hidden" while minimized.
    final state = WidgetsBinding.instance.lifecycleState;
    _windowFocused = state == null || state == AppLifecycleState.resumed;
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) =>
          _windowFocused = state == AppLifecycleState.resumed,
    );

    if (_desktop) {
      _watcher = ClipboardWatcher(
        onChanged: _clipboardChanged,
        read: widget.readClipboard,
      )..start();
    }
  }

  @override
  void dispose() {
    _watcher?.stop();
    _lifecycle.dispose();
    _incoming?.dispose();
    _input.dispose();
    super.dispose();
  }

  void _update() {
    final text = _input.text;
    setState(() {
      _result = processText(text, _langCode);
      _status = _statusFor(text);
    });
  }

  String _statusFor(String text) {
    if (text.trim().isEmpty) return '';

    final detected = detectLanguage(decodeHtmlEntities(text));
    if (detected == null) return 'No Greek, Cyrillic or Armenian text found';
    if (_langCode == auto) return 'Detected: ${_langNames[detected]}';

    final sameScript =
        detected == _langCode ||
        {detected, _langCode}.containsAll(const ['ru', 'uk']);
    if (!sameScript) {
      return 'Text looks like ${_langNames[detected]}, '
          'but ${_langNames[_langCode]} is selected';
    }
    return '';
  }

  void _receive(IncomingText incoming) {
    if (!mounted) return;
    _input.text = incoming.text;
    setState(() => _canReplace = incoming.canReplace);
  }

  void _clipboardChanged(String text) {
    // A copy made inside this window (e.g. part of the input) is not new
    // text to process: don't overwrite what the user is editing.
    if (_windowFocused || !mounted) return;
    _input.text = text;
  }

  void _setWatchClipboard(bool value) {
    setState(() => _watchClipboard = value);
    _watcher?.enabled = value;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    // Ctrl+Q quits. The physical key works with any keyboard layout (Greek too).
    if (_desktop &&
        event is KeyDownEvent &&
        event.physicalKey == PhysicalKeyboardKey.keyQ &&
        HardwareKeyboard.instance.isControlPressed) {
      ServicesBinding.instance.exitApplication(AppExitType.required);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _replace() async {
    if (_result.isEmpty) return;
    await _incoming?.replaceText(_result);
  }

  void _setLanguage(String? code) {
    if (code == null) return;
    _langCode = code;
    _update();
  }

  Future<void> _paste() async {
    String? text;
    try {
      text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } catch (_) {
      text = null;
    }
    if (!mounted) return;

    if (text == null) {
      _showMessage(
        'The browser did not allow reading the clipboard. '
        'Paste into the input field with Ctrl+V instead.',
      );
      return;
    }
    _input.text = text;
  }

  Future<void> _copy() async {
    if (_result.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _result));
    // don't feed our own result back into the input
    _watcher?.ignore(_result);
    if (mounted) _showMessage('Result copied');
  }

  void _clear() => _input.clear();

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _showAbout() {
    showAboutDialog(
      context: context,
      applicationName: 'Decode Transliterate',
      applicationVersion: packageVersion,
      children: const [
        Text(
          'Decodes HTML entities (&#1055; &amp; &nbsp; …) and transliterates '
          'Greek, Russian, Ukrainian and Armenian text to Latin.\n\n'
          'Paste or type text in the input field, pick a language or leave it '
          'on Auto-detect, and copy the result.\n\n'
          'On Android, share text to the app or pick "Transliterate" in '
          'the text selection menu of any app.\n\n'
          'On Windows, text you copy in other apps is picked up '
          'automatically while "Watch clipboard" is on.\n\n'
          'ESC clears the fields, Ctrl+Q quits (desktop).',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _clear},
      child: Focus(
        autofocus: true,
        onKeyEvent: _onKey,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Decode & Transliterate'),
            actions: [
              IconButton(
                tooltip: 'About',
                icon: const Icon(Icons.info_outline),
                onPressed: _showAbout,
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    TextField(
                      key: const Key('input'),
                      controller: _input,
                      minLines: 4,
                      maxLines: 10,
                      keyboardType: TextInputType.multiline,
                      decoration: InputDecoration(
                        labelText: 'Input',
                        hintText:
                            'Paste text or HTML entities, '
                            'e.g. &#1055;&#1088;&#1080;&#1074;&#1077;&#1090;',
                        alignLabelWithHint: true,
                        border: const OutlineInputBorder(),
                        suffixIcon: _input.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear',
                                icon: const Icon(Icons.clear),
                                onPressed: _clear,
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        DropdownMenu<String>(
                          key: const Key('language'),
                          label: const Text('Language'),
                          initialSelection: _langCode,
                          onSelected: _setLanguage,
                          requestFocusOnTap: false,
                          dropdownMenuEntries: [
                            for (final entry in supportedLanguages.entries)
                              DropdownMenuEntry(
                                value: entry.value,
                                label: entry.key,
                              ),
                          ],
                        ),
                        if (_desktop)
                          FilterChip(
                            key: const Key('watch-clipboard'),
                            label: const Text('Watch clipboard'),
                            tooltip:
                                'Put text copied in other apps '
                                'into the input field',
                            selected: _watchClipboard,
                            onSelected: _setWatchClipboard,
                          ),
                        if (_status.isNotEmpty)
                          Text(
                            _status,
                            key: const Key('status'),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Result',
                        border: OutlineInputBorder(),
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 96),
                        child: SelectableText(
                          _result,
                          key: const Key('result'),
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (_canReplace)
                          FilledButton.icon(
                            key: const Key('replace'),
                            onPressed: _result.isEmpty ? null : _replace,
                            icon: const Icon(Icons.find_replace),
                            label: const Text('Replace text'),
                          ),
                        FilledButton.icon(
                          onPressed: _result.isEmpty ? null : _copy,
                          icon: const Icon(Icons.copy),
                          label: const Text('Copy result'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: _paste,
                          icon: const Icon(Icons.content_paste),
                          label: const Text('Paste clipboard'),
                        ),
                        TextButton.icon(
                          onPressed: _clear,
                          icon: const Icon(Icons.clear_all),
                          label: const Text('Clear'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
