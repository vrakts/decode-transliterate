import 'package:decode_transliterate/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

String resultText(WidgetTester tester) =>
    tester.widget<SelectableText>(find.byKey(const Key('result'))).data!;

void main() {
  testWidgets('decodes and transliterates as you type', (tester) async {
    await tester.pumpWidget(const DecodeTransliterateApp());

    await tester.enterText(
      find.byKey(const Key('input')),
      '&#1055&#1088&#1080&#1074&#1077&#1090',
    );
    await tester.pump();

    expect(resultText(tester), 'Privet');
    expect(find.text('Detected: Russian'), findsOneWidget);
  });

  testWidgets('warns when the selected language does not match', (
    tester,
  ) async {
    await tester.pumpWidget(const DecodeTransliterateApp());

    await tester.tap(find.byKey(const Key('language')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Greek').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('input')), 'Привет');
    await tester.pump();

    expect(resultText(tester), 'Привет');
    expect(
      find.text('Text looks like Russian, but Greek is selected'),
      findsOneWidget,
    );
  });

  testWidgets('ESC clears the fields', (tester) async {
    await tester.pumpWidget(const DecodeTransliterateApp());

    await tester.enterText(find.byKey(const Key('input')), 'ΘΕΣΣΑΛΟΝΙΚΗ');
    await tester.pump();
    expect(resultText(tester), 'THESSALONIKI');

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(resultText(tester), '');
  });
}
