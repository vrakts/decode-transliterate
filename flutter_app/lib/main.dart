import 'package:material_ui/material_ui.dart';

import 'home_page.dart';

void main() {
  runApp(const DecodeTransliterateApp());
}

class DecodeTransliterateApp extends StatelessWidget {
  const DecodeTransliterateApp({super.key});

  static const Color _seed = Color(0xFF1E5AA8);
  static const List<String> _fontFallback = ['NotoSansArmenian'];

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Decode & Transliterate',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _seed),
        fontFamilyFallback: _fontFallback,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seed,
          brightness: Brightness.dark,
        ),
        fontFamilyFallback: _fontFallback,
      ),
      home: const HomePage(),
    );
  }
}
