import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ThemeToggle extends StatelessWidget {
  const ThemeToggle({this.isAmharic = false, super.key});

  final bool isAmharic;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppThemeController.isDark,
      builder: (context, isDark, child) {
        return IconButton(
          tooltip: isAmharic
              ? (isDark ? 'ወደ ብርሃን ገጽታ ቀይር' : 'ወደ ጨለማ ገጽታ ቀይር')
              : (isDark ? 'Switch to light theme' : 'Switch to dark theme'),
          onPressed: AppThemeController.toggle,
          icon: Icon(
            isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          ),
        );
      },
    );
  }
}
