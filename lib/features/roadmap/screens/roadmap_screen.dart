import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../mind_map/mind_map_screen.dart';
import '../state/roadmap_controller.dart';
import '../state/roadmap_state.dart';
import '../theme/roadmap_theme_data.dart';
import 'roadmap_theme_debug_screen.dart';

/// Roadmap entry point with a persisted theme override scoped to this feature.
class RoadmapScreen extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final roadmapState = ref.watch(roadmapControllerProvider).asData?.value;
    final preference =
        roadmapState?.themePreference ?? RoadmapThemePreference.system;
    final systemIsDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final dark = switch (preference) {
      RoadmapThemePreference.system => systemIsDark,
      RoadmapThemePreference.light => false,
      RoadmapThemePreference.dark => true,
    };
    final brightness = dark ? Brightness.dark : Brightness.light;
    final theme = RoadmapThemeData.apply(Theme.of(context), brightness);

    return Theme(
      data: theme,
      child: Builder(
        builder: (context) => MindMapScreen(
          isAmharic: isAmharic,
          onLanguageChanged: onLanguageChanged,
          category: category,
          themeAction: IconButton(
            tooltip: dark ? 'Switch to light theme' : 'Switch to dark theme',
            onPressed: roadmapState == null
                ? null
                : () {
                    final nextPreference = dark
                        ? RoadmapThemePreference.light
                        : RoadmapThemePreference.dark;
                    ref
                        .read(roadmapControllerProvider.notifier)
                        .setThemePreference(nextPreference);
                  },
            icon: Icon(
              dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
          ),
          onOpenThemeDebug: () {
            Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const RoadmapThemeDebugScreen(),
              ),
            );
          },
        ),
      ),
    );
  }
}
