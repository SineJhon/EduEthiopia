import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../mind_map/mind_map_screen.dart';
import '../theme/roadmap_theme_data.dart';
import 'roadmap_theme_debug_screen.dart';

/// Roadmap entry point with an isolated, persisted light/dark override.
class RoadmapScreen extends StatefulWidget {
  const RoadmapScreen({
    this.isAmharic = false,
    this.onLanguageChanged,
    this.category = 'Freshman',
    super.key,
  });

  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;
  final String category;

  @override
  State<RoadmapScreen> createState() => _RoadmapScreenState();
}

class _RoadmapScreenState extends State<RoadmapScreen> {
  static const _themePreferenceKey = 'roadmap_theme_override_v1';
  bool? _darkOverride;

  @override
  void initState() {
    super.initState();
    _loadThemeOverride();
  }

  Future<void> _loadThemeOverride() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final storedMode = preferences.getString(_themePreferenceKey);
      if (!mounted) return;
      setState(() {
        _darkOverride = switch (storedMode) {
          'dark' => true,
          'light' => false,
          _ => null,
        };
      });
    } catch (_) {
      // A preferences failure leaves the screen following the system theme.
    }
  }

  bool _isDark(BuildContext context) {
    return _darkOverride ??
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
  }

  Future<void> _toggleTheme() async {
    final nextValue = !_isDark(context);
    setState(() => _darkOverride = nextValue);
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
        _themePreferenceKey,
        nextValue ? 'dark' : 'light',
      );
    } catch (_) {
      // Keep the in-memory selection if storage is unavailable.
    }
  }

  void _openThemeDebug() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const RoadmapThemeDebugScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final brightness = dark ? Brightness.dark : Brightness.light;
    final theme = RoadmapThemeData.apply(Theme.of(context), brightness);

    return Theme(
      data: theme,
      child: Builder(
        builder: (context) => MindMapScreen(
          isAmharic: widget.isAmharic,
          onLanguageChanged: widget.onLanguageChanged,
          category: widget.category,
          themeAction: IconButton(
            tooltip: dark ? 'Switch to light theme' : 'Switch to dark theme',
            onPressed: _toggleTheme,
            icon: Icon(
              dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
          ),
          onOpenThemeDebug: _openThemeDebug,
        ),
      ),
    );
  }
}
