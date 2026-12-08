import 'package:flutter/material.dart';

import 'roadmap_colors.dart';

/// Adds roadmap tokens to a copy of the active app theme without changing the
/// app-wide light or dark theme.
abstract final class RoadmapThemeData {
  static ThemeData apply(ThemeData base, Brightness brightness) {
    final colors = brightness == Brightness.dark
        ? RoadmapColors.dark
        : RoadmapColors.light;
    final scheme = base.colorScheme.copyWith(
      brightness: brightness,
      primary: colors.g1,
      onPrimary: Colors.white,
      secondary: colors.gold,
      onSecondary: const Color(0xFF12251A),
      error: colors.red,
      surface: colors.card,
      onSurface: colors.text,
      onSurfaceVariant: colors.muted,
      outline: colors.line,
      outlineVariant: colors.line,
    );
    final extensions = base.extensions.values
        .where((extension) => extension is! RoadmapColors)
        .toList();
    extensions.add(colors);

    return base.copyWith(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.bg,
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
