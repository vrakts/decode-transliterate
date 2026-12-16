import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:decode_transliterate_core/decode_transliterate_core.dart';

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption(
      'lang',
      abbr: 'l',
      defaultsTo: auto,
      allowed: [auto, ...langCodes],
      help: 'Language code.',
    )
    ..addFlag('help', abbr: 'h', negatable: false, help: 'Show this help.')
    ..addFlag('version', negatable: false, help: 'Show the version.');

  final ArgResults args;
  try {
    args = parser.parse(arguments);
  } on FormatException catch (e) {
    stderr.writeln('error: ${e.message}');
    exit(2);
  }

  if (args.flag('help')) {
    stdout.writeln('Decode HTML entities and transliterate text to Latin.\n');
    stdout.writeln('Usage: decode_transliterate [--lang CODE] [TEXT | -]\n');
    stdout.writeln('With no TEXT, or with -, the text is read from stdin.\n');
    stdout.writeln(parser.usage);
    return;
  }

  if (args.flag('version')) {
    stdout.writeln('decode_transliterate $packageVersion');
    return;
  }

  final rest = args.rest;
  final String text;
  if (rest.isEmpty || (rest.length == 1 && rest.first == '-')) {
    text = await stdin.transform(utf8.decoder).join();
  } else {
    text = rest.join(' ');
  }

  final result = processText(text, args.option('lang')!);

  stdout.encoding = utf8;
  // Text read from stdin usually ends with a newline already.
  if (result.endsWith('\n')) {
    stdout.write(result);
  } else {
    stdout.writeln(result);
  }
}
