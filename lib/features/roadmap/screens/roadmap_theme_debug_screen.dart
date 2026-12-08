import 'package:flutter/material.dart';

import '../theme/roadmap_colors.dart';
import '../theme/roadmap_theme_data.dart';
import '../widgets/roadmap_icon.dart';

/// Development-only reference for reviewing every roadmap token and glyph.
class RoadmapThemeDebugScreen extends StatelessWidget {
  const RoadmapThemeDebugScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Roadmap theme preview')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final brightness in Brightness.values)
                    _ThemePreview(
                      theme: RoadmapThemeData.apply(baseTheme, brightness),
                      brightness: brightness,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemePreview extends StatelessWidget {
  const _ThemePreview({required this.theme, required this.brightness});

  final ThemeData theme;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: theme,
      child: Builder(
        builder: (context) {
          final colors = RoadmapColors.of(context);
          final samples = <String, Color>{
            'bg': colors.bg,
            'card': colors.card,
            'text': colors.text,
            'muted': colors.muted,
            'line': colors.line,
            'lock': colors.lock,
            'g1': colors.g1,
            'g2': colors.g2,
            'gold': colors.gold,
            'red': colors.red,
            'orange': colors.orange,
            'cyan': colors.cyan,
          };
          return Container(
            margin: const EdgeInsets.only(bottom: 20),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.bg,
              border: Border.all(color: colors.line),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  brightness == Brightness.dark ? 'Dark theme' : 'Light theme',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: samples.entries
                      .map(
                        (entry) =>
                            _ColorSample(name: entry.key, color: entry.value),
                      )
                      .toList(),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 18,
                  runSpacing: 16,
                  children: RoadmapIconName.values
                      .map(
                        (name) => SizedBox(
                          width: 58,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              RoadmapIcon(name: name, color: colors.text),
                              const SizedBox(height: 4),
                              Text(
                                name.name,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ColorSample extends StatelessWidget {
  const _ColorSample({required this.name, required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 82,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 82,
            height: 34,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          const SizedBox(height: 4),
          Text(name, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}
