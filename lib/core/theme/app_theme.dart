import 'package:flutter/material.dart';

import 'convo_palette.dart';

abstract final class AppTheme {
  static const String _fontFamily = 'Manrope';

  static final ThemeData dark = _buildTheme(
    brightness: Brightness.dark,
    palette: ConvoPalette.dark,
  );

  static final ThemeData light = _buildTheme(
    brightness: Brightness.light,
    palette: ConvoPalette.light,
  );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required ConvoPalette palette,
  }) {
    final isDark = brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: _fontFamily,
      scaffoldBackgroundColor: palette.background,
      colorScheme: isDark
          ? ColorScheme.dark(
              primary: palette.primary,
              surface: palette.cardBg,
              error: palette.dangerText,
              onPrimary: Colors.white,
              onSurface: palette.textPrimary,
            )
          : ColorScheme.light(
              primary: palette.primary,
              surface: palette.cardBg,
              error: palette.dangerText,
              onPrimary: Colors.white,
              onSurface: palette.textPrimary,
            ),
      extensions: [palette],
    );
  }
}
