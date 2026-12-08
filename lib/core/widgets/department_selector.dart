import 'package:flutter/material.dart';

import '../course_catalog.dart';

/// The shared department picker used by the dashboard and Roadmap.
class DepartmentSelector extends StatelessWidget {
  const DepartmentSelector({
    required this.department,
    required this.isAmharic,
    required this.onChanged,
    super.key,
  });

  final String department;
  final bool isAmharic;
  final ValueChanged<String> onChanged;

  String _label(String value) {
    if (!isAmharic) return value;
    return switch (value) {
      'Pre-Engineering' => 'ፕሪ-ኢንጂነሪንግ',
      'Others' => 'ሌሎች',
      _ => 'ፍሬሽማን',
    };
  }

  String _shortLabel(String value) {
    if (isAmharic) return _label(value);
    return value == 'Pre-Engineering' ? 'Pre-Eng.' : value;
  }

  String _description(String value) {
    if (!isAmharic) {
      return switch (value) {
        'Pre-Engineering' => 'Engineering preparation',
        'Others' => 'Additional study areas',
        _ => 'First-year courses',
      };
    }
    return switch (value) {
      'Pre-Engineering' => 'የኢንጂነሪንግ ዝግጅት',
      'Others' => 'ተጨማሪ የጥናት አማራጮች',
      _ => 'የመጀመሪያ ዓመት ኮርሶች',
    };
  }

  IconData _icon(String value) => switch (value) {
    'Pre-Engineering' => Icons.construction_rounded,
    'Others' => Icons.account_balance_rounded,
    _ => Icons.school_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return PopupMenuButton<String>(
      tooltip: _label(department),
      position: PopupMenuPosition.under,
      constraints: const BoxConstraints(minWidth: 220, maxWidth: 220),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 10,
      color: colorScheme.surface,
      onSelected: onChanged,
      itemBuilder: (context) => courseSubjectsByDepartment.keys.map((value) {
        final selected = department == value;
        return PopupMenuItem<String>(
          value: value,
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: selected
                      ? colorScheme.primaryContainer
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _icon(value),
                  size: 19,
                  color: selected
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _label(value),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _description(value),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: colorScheme.primary,
                ),
            ],
          ),
        );
      }).toList(),
      child: Container(
        constraints: const BoxConstraints(
          minWidth: 112,
          maxWidth: 112,
          minHeight: 44,
          maxHeight: 44,
        ),
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: colorScheme.primary.withValues(alpha: 0.28),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 9),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _icon(department),
                size: 16,
                color: colorScheme.onPrimary,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                _shortLabel(department),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 17,
              color: colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}
