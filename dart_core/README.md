# decode_transliterate_core

Pure Dart port of the Python `decode_transliterate` package, used by the
Flutter app in `../flutter_app` and as a command-line tool.

It gives exactly the same results as the Python version:

- `lib/src/tables.g.dart` and `lib/src/entities.g.dart` are generated from the
  Python `transliterate` library and Python's `html` module by
  `tool/generate_dart_tables.py` (run it from the repository root);
- `test/golden.g.json` holds Python outputs that `dart test` compares against.

## Use

```dart
import 'package:decode_transliterate_core/decode_transliterate_core.dart';

processText('&#1055&#1088&#1080&#1074&#1077&#1090', auto); // Privet
```

## CLI

```bash
dart run decode_transliterate "&#1055&#1088&#1080&#1074&#1077&#1090"
echo "ΘΕΣΣΑΛΟΝΙΚΗ" | dart run decode_transliterate --lang el
dart compile exe bin/decode_transliterate.dart -o decode_transliterate
```

## Test

```bash
dart test
```
