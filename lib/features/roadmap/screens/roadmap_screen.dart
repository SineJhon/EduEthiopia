import 'package:flutter/material.dart';

import '../../mind_map/mind_map_screen.dart';

/// Roadmap feature entry point.
///
/// The existing roadmap journey remains the implementation during Phase 0;
/// later phases will replace this adapter with the dedicated feature screens.
class RoadmapScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return MindMapScreen(
      isAmharic: isAmharic,
      onLanguageChanged: onLanguageChanged,
      category: category,
    );
  }
}