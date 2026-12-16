import 'package:decode_transliterate/home_page.dart';
import 'package:decode_transliterate/incoming_text.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const channel = MethodChannel('decode_transliterate/incoming_text');

/// Fakes MainActivity.kt: answers takeIncomingText with [incoming] and
/// records the calls.
List<MethodCall> fakeAndroid(Map<String, Object>? incoming) {
  final calls = <MethodCall>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'takeIncomingText') return incoming;
        return null;
      });
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );
  return calls;
}

Future<void> pumpHome(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(home: HomePage(incomingTextChannel: IncomingTextChannel())),
  );
  await tester.pumpAndSettle();
}

String resultText(WidgetTester tester) =>
    tester.widget<SelectableText>(find.byKey(const Key('result'))).data!;

void main() {
  testWidgets('shared text fills the input', (tester) async {
    fakeAndroid({'text': 'Москва', 'canReplace': false});
    await pumpHome(tester);

    expect(resultText(tester), 'Moskva');
    expect(find.byKey(const Key('replace')), findsNothing);
  });

  testWidgets('selected text can be replaced with the result', (tester) async {
    final calls = fakeAndroid({'text': 'ΘΕΣΣΑΛΟΝΙΚΗ', 'canReplace': true});
    await pumpHome(tester);

    expect(resultText(tester), 'THESSALONIKI');

    await tester.tap(find.byKey(const Key('replace')));
    await tester.pump();

    expect(calls.last.method, 'replaceText');
    expect(calls.last.arguments, {'text': 'THESSALONIKI'});
  });

  testWidgets('text arriving while the app is open', (tester) async {
    fakeAndroid(null);
    await pumpHome(tester);
    expect(resultText(tester), '');

    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(
            const MethodCall('incomingText', {
              'text': '&#1055;&#1088;',
              'canReplace': false,
            }),
          ),
          (_) {},
        );
    await tester.pump();

    expect(resultText(tester), 'Pr');
  });
}
