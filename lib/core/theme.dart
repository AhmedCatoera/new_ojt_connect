import 'package:flutter/material.dart';

class AppTheme {
  static const Color seed = Color(0xFF2457C5);
  static const Color deepNavy = Color(0xFF173B8A);
  static const Color emerald = Color(0xFF1B8A4B);

  static const Color lightBackground = Color(0xFFF5F7FB);
  static const Color lightBorder = Color(0xFFE4E8F0);
  static const Color lightInputBorder = Color(0xFFD5DAE5);

  static const Color darkBackground = Color(0xFF0E1422);
  static const Color darkSurface = Color(0xFF161F33);
  static const Color darkSurfaceHigh = Color(0xFF1E2942);
  static const Color darkBorder = Color(0xFF263350);

  /// Brand gradient used for hero headers and the splash screen.
  static LinearGradient heroGradient(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const [Color(0xFF1D439E), Color(0xFF112252)]
          : const [seed, deepNavy],
    );
  }

  static Color cardBorder(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkBorder
        : lightBorder;
  }

  static ThemeData light() {
    final base = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
    );
    final scheme = base.copyWith(
      primary: seed,
      surface: Colors.white,
      surfaceContainerHighest: const Color(0xFFEDF1F9),
      outlineVariant: lightBorder,
    );
    return _buildTheme(
      scheme: scheme,
      scaffoldBg: lightBackground,
      inputFill: Colors.white,
      inputBorderColor: lightInputBorder,
      navBg: Colors.white,
    );
  }

  static ThemeData dark() {
    final base = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    );
    final scheme = base.copyWith(
      primary: const Color(0xFF6B9BFF),
      onPrimary: const Color(0xFF0A1B42),
      surface: darkSurface,
      surfaceContainerHighest: darkSurfaceHigh,
      outlineVariant: darkBorder,
    );
    return _buildTheme(
      scheme: scheme,
      scaffoldBg: darkBackground,
      inputFill: darkSurfaceHigh,
      inputBorderColor: darkBorder,
      navBg: darkSurface,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required Color scaffoldBg,
    required Color inputFill,
    required Color inputBorderColor,
    required Color navBg,
  }) {
    OutlineInputBorder border(Color c, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navBg,
        elevation: 3,
        indicatorColor: scheme.primary.withAlpha(32),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        border: border(inputBorderColor),
        enabledBorder: border(inputBorderColor),
        focusedBorder: border(scheme.primary, 1.5),
        errorBorder: border(scheme.error),
        focusedErrorBorder: border(scheme.error, 1.5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: BorderSide(color: inputBorderColor),
        selectedColor: scheme.primary,
        secondarySelectedColor: scheme.primary,
        backgroundColor: inputFill,
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        secondaryLabelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: scheme.onPrimary,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          side: BorderSide(color: inputBorderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
