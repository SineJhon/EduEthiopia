import 'package:flutter/material.dart';

import 'department_selection_screen.dart';

/// Mind Map entry point — now a gamified study roadmap.
class MindMapScreen extends StatefulWidget {
  const MindMapScreen({
    this.isAmharic = false,
    this.onLanguageChanged,
    this.category = 'Freshman',
    this.themeAction,
    this.onOpenThemeDebug,
    super.key,
  });

  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;
  final String category;
  final Widget? themeAction;
  final VoidCallback? onOpenThemeDebug;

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
      themeAction: widget.themeAction,
      onOpenThemeDebug: widget.onOpenThemeDebug,
    );
  }
}
