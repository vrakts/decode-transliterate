import 'package:decode_transliterate/clipboard_watcher.dart';
import 'package:decode_transliterate/home_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A clipboard the tests can change.
class FakeClipboard {
  FakeClipboard(this.text);

  String? text;

  Future<String?> read() async => text;
}

String resultText(WidgetTester tester) =>
    tester.widget<SelectableText>(find.byKey(const Key('result'))).data!;

String inputText(WidgetTester tester) =>
    tester.widget<TextField>(find.byKey(const Key('input'))).controller!.text;

const tick = Duration(milliseconds: 900);

void main() {
  group('ClipboardWatcher', () {
    test('ignores the start-up content, reports changes', () async {
      final clipboard = FakeClipboard('old');
      final seen = <String>[];
      final watcher = ClipboardWatcher(
        onChanged: seen.add,
        read: clipboard.read,
      );

      await watcher.start();
      await watcher.poll();
      expect(seen, isEmpty);

      clipboard.text = 'Москва';
      await watcher.poll();
      await watcher.poll();
      expect(seen, ['Москва']);

      clipboard.text = '   ';
      await watcher.poll();
      expect(seen, ['Москва']);
      watcher.stop();
    });

    test('disabled: keeps track without reporting', () async {
      final clipboard = FakeClipboard('');
      final seen = <String>[];
      final watcher = ClipboardWatcher(
        onChanged: seen.add,
        read: clipboard.read,
      );
      await watcher.start();

      watcher.enabled = false;
      clipboard.text = 'a';
      await watcher.poll();
      watcher.enabled = true;
      await watcher.poll();
      expect(seen, isEmpty);
      watcher.stop();
    });

    test('ignore() skips text the app copied itself', () async {
      final clipboard = FakeClipboard('');
      final seen = <String>[];
      final watcher = ClipboardWatcher(
        onChanged: seen.add,
        read: clipboard.read,
      );
      await watcher.start();

      watcher.ignore('Privet');
      clipboard.text = 'Privet';
      await watcher.poll();
      expect(seen, isEmpty);
      watcher.stop();
    });
  });

  group('desktop app', () {
    late FakeClipboard clipboard;

    Future<void> pumpDesktop(WidgetTester tester) async {
      clipboard = FakeClipboard('already there');
      await tester.pumpWidget(
        MaterialApp(
          home: HomePage(desktop: true, readClipboard: clipboard.read),
        ),
      );
      await tester.pump();
      addTearDown(() => tester.pumpWidget(const SizedBox()));
    }

    Future<void> setFocused(WidgetTester tester, bool focused) async {
      tester.binding.handleAppLifecycleStateChanged(
        focused ? AppLifecycleState.resumed : AppLifecycleState.inactive,
      );
      await tester.pump();
    }

    testWidgets('text copied in another app fills the input', (tester) async {
      await pumpDesktop(tester);
      await setFocused(tester, false);

      await tester.pump(tick);
      expect(inputText(tester), '', reason: 'start-up content is ignored');

      clipboard.text = '&#1055;&#1088;&#1080;';
      await tester.pump(tick);
      await tester.pump();
      expect(resultText(tester), 'Pri');

      await setFocused(tester, true);
    });

    testWidgets('copies made inside the focused window are ignored', (
      tester,
    ) async {
      await pumpDesktop(tester);
      await setFocused(tester, true);

      await tester.enterText(find.byKey(const Key('input')), 'Москва');
      clipboard.text = 'Мос';
      await tester.pump(tick);
      await tester.pump();

      expect(inputText(tester), 'Москва');
    });

    testWidgets('Watch clipboard can be turned off', (tester) async {
      await pumpDesktop(tester);
      await tester.tap(find.byKey(const Key('watch-clipboard')));
      await tester.pump();
      await setFocused(tester, false);

      clipboard.text = 'Москва';
      await tester.pump(tick);
      await tester.pump();
      expect(inputText(tester), '');

      await setFocused(tester, true);
    });

    testWidgets('Copy result does not come back as input', (tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await pumpDesktop(tester);
      await tester.enterText(find.byKey(const Key('input')), 'Москва');
      await tester.pump();
      await tester.ensureVisible(find.text('Copy result'));
      await tester.tap(find.text('Copy result'));
      await tester.pump();
      expect(copied, ['Moskva']);

      await setFocused(tester, false);
      clipboard.text = 'Moskva';
      await tester.pump(tick);
      await tester.pump();
      expect(inputText(tester), 'Москва');

      await setFocused(tester, true);
    });
  });
}
