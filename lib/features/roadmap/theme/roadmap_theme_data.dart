import 'package:flutter/material.dart';

import 'roadmap_colors.dart';

/// Adds roadmap tokens to a copy of the active app theme without changing the
/// app-wide light or dark theme.
abstract final class RoadmapThemeData {
  static ThemeData apply(ThemeData base, Brightness brightness) {
    final colors = brightness == Brightness.dark
        ? RoadmapColors.dark
        : RoadmapColors.light;
    final isDark = brightness == Brightness.dark;
    final scheme = base.colorScheme.copyWith(
      brightness: brightness,
      primary: colors.g1,
      onPrimary: Colors.white,
      primaryContainer: isDark
          ? const Color(0xFF244A35)
          : const Color(0xFFDCEFE3),
      onPrimaryContainer: isDark
          ? const Color(0xFFE9F7ED)
          : const Color(0xFF0A4D31),
      secondary: colors.gold,
      onSecondary: const Color(0xFF12251A),
      secondaryContainer: isDark
          ? const Color(0xFF493A1D)
          : const Color(0xFFF6E8C4),
      onSecondaryContainer: isDark
          ? const Color(0xFFFFE8B0)
          : const Color(0xFF573E00),
      error: colors.red,
      surface: colors.card,
      onSurface: colors.text,
      onSurfaceVariant: colors.muted,
      surfaceContainerHighest: isDark
          ? const Color(0xFF2A3C30)
          : const Color(0xFFE7EFE9),
      outline: colors.line,
      outlineVariant: colors.line,
      surfaceTint: Colors.transparent,
    );
    final extensions = base.extensions.values
        .where((extension) => extension is! RoadmapColors)
        .toList();
    extensions.add(colors);

    return base.copyWith(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.bg,
      dividerColor: colors.line,
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: colors.bg,
        foregroundColor: colors.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      popupMenuTheme: base.popupMenuTheme.copyWith(
        color: colors.card,
        surfaceTintColor: Colors.transparent,
        textStyle: TextStyle(color: colors.text),
      ),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(
        backgroundColor: colors.card,
        surfaceTintColor: Colors.transparent,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: colors.text,
        displayColor: colors.text,
      ),
      cardTheme: base.cardTheme.copyWith(
        color: colors.card,
        surfaceTintColor: Colors.transparent,
      ),
      extensions: extensions,
    );
  }
}
