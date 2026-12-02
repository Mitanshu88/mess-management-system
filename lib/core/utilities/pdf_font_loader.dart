import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;

/// Loads bundled Unicode-capable Roboto fonts for `package:pdf`.
class PdfFontLoader {
  PdfFontLoader._();

  static pw.ThemeData? _cachedTheme;

  static Future<pw.ThemeData?> loadTheme() async {
    if (_cachedTheme != null) return _cachedTheme;

    try {
      final regularData =
          await rootBundle.load('assets/fonts/Roboto-Regular.ttf');
      final boldData = await rootBundle.load('assets/fonts/Roboto-Bold.ttf');
      final regular = pw.Font.ttf(regularData);
      final bold = pw.Font.ttf(boldData);

      _cachedTheme = pw.ThemeData.withFont(
        base: regular,
        bold: bold,
      );
      return _cachedTheme;
    } catch (_) {
      return null;
    }
  }
}
