import 'package:flutter/material.dart';

import 'department_selection_screen.dart';

/// Mind Map entry point — now a gamified study roadmap.
///
/// Tapping this from the dashboard opens a week-by-week learning journey:
/// department → subject → integrated notes → practice quizzes → mid-terms →
/// finals. Each checkpoint is gated: students must pass a unit quiz (>=70%)
/// before the next one unlocks.
class MindMapScreen extends StatefulWidget {
  const MindMapScreen({
    this.isAmharic = false,
    this.onLanguageChanged,
    this.category = 'Freshman',
    super.key,
  });

  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;
  final String category;

  @override
  State<MindMapScreen> createState() => _MindMapScreenState();
}

class _MindMapScreenState extends State<MindMapScreen> {
  late bool _isAmharic;

  @override
  void initState() {
    super.initState();
    _isAmharic = widget.isAmharic;
  }

  @override
  Widget build(BuildContext context) {
    return DepartmentSelectionScreen(
      isAmharic: _isAmharic,
      onLanguageChanged: widget.onLanguageChanged,
    );
  }
}
