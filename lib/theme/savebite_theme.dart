import 'package:flutter/material.dart';

/// Design tokens dari SaveBite Design System di Figma.
class SaveBiteColors {
  const SaveBiteColors._();

  /// `--paper`: latar belakang utama bernuansa krem-hijau muda.
  static const Color paper = Color(0xFFEFF4BD);

  /// `--accent-dark-green`: latar navbar, dropdown navigasi, dan footer.
  static const Color accentDarkGreen = Color(0xFF23361A);

  /// `--ink-dark`: warna teks utama dan border input.
  static const Color inkDark = Color(0xFF362F22);

  /// `--ink-light`: warna teks terang dan isi background input.
  static const Color inkLight = Color(0xFFFCFFE6);

  /// `--line`: warna tautan aksen & warna tengah gradien tombol utama.
  static const Color line = Color(0xFF556F30);

  /// `--accent-green`: warna ujung kanan gradien tombol utama & aksen logo.
  static const Color accentGreen = Color(0xFFA2B448);

  /// `--accent-blue`: warna tombol Login pada dropdown navbar.
  static const Color accentBlue = Color(0xFF52707B);

  /// Warna error yang harmonis dengan palet kertas SaveBite.
  static const Color error = Color(0xFFB3261E);
  static const Color errorContainer = Color(0xFFFADBD8);
  static const Color onErrorContainer = Color(0xFF641E16);

  /// Gradien tombol utama (`gradient-button` dari Figma).
  static const LinearGradient primaryButtonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [inkDark, line, accentGreen],
    stops: [0.0769, 0.5144, 1.0],
  );
}

/// Tema global Material 3 SaveBite yang diselaraskan dengan Figma Design System.
class SaveBiteTheme {
  const SaveBiteTheme._();

  static ThemeData build() {
    final base = ColorScheme.fromSeed(
      seedColor: SaveBiteColors.line,
      brightness: Brightness.light,
    );

    final colorScheme = base.copyWith(
      primary: SaveBiteColors.accentDarkGreen,
      onPrimary: SaveBiteColors.inkLight,
      secondary: SaveBiteColors.accentBlue,
      onSecondary: SaveBiteColors.inkLight,
      tertiary: SaveBiteColors.accentGreen,
      surface: SaveBiteColors.paper,
      onSurface: SaveBiteColors.inkDark,
      onSurfaceVariant: SaveBiteColors.inkDark.withValues(alpha: 0.7),
      outline: SaveBiteColors.inkDark,
      error: SaveBiteColors.error,
      errorContainer: SaveBiteColors.errorContainer,
      onErrorContainer: SaveBiteColors.onErrorContainer,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Poppins',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: SaveBiteColors.paper,
      appBarTheme: const AppBarTheme(
        backgroundColor: SaveBiteColors.accentDarkGreen,
        foregroundColor: SaveBiteColors.inkLight,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: SaveBiteColors.accentDarkGreen,
        contentTextStyle: TextStyle(
          color: SaveBiteColors.inkLight,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  static InputDecoration inputDecoration({
    required String hintText,
    String? errorText,
    Widget? suffixIcon,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(
        color: SaveBiteColors.inkDark,
        width: 2,
      ),
    );
    final errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(
        color: SaveBiteColors.error,
        width: 2,
      ),
    );

    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(
        color: SaveBiteColors.inkDark.withValues(alpha: 0.55),
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
      filled: true,
      fillColor: SaveBiteColors.inkLight,
      errorText: errorText,
      errorMaxLines: 3,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: SaveBiteColors.line,
          width: 2.2,
        ),
      ),
      errorBorder: errorBorder,
      focusedErrorBorder: errorBorder,
      suffixIcon: suffixIcon,
    );
  }
}
