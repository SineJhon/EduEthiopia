// Department selection screen — the entry point to the gamified study roadmap.
// Students pick their department (Freshman / Pre-Engineering / Others), and
// the roadmap builds a week-by-week learning journey for that department.

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_dimensions.dart';
import '../../core/design/app_typography.dart';
import '../../core/localization/app_strings.dart';
import '../../core/widgets/animated/page_transition.dart';
import '../../core/widgets/language_toggle.dart';
import '../../core/widgets/theme_toggle.dart';
import 'roadmap_screen.dart';

/// Screen where the student chooses a department before starting the roadmap.
class DepartmentSelectionScreen extends StatefulWidget {
  const DepartmentSelectionScreen({
    this.isAmharic = false,
    this.onLanguageChanged,
    super.key,
  });

  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;

  @override
  State<DepartmentSelectionScreen> createState() => _DepartmentSelectionScreenState();
}

class _DepartmentSelectionScreenState extends State<DepartmentSelectionScreen> {
  late bool _isAmharic;
  String? _selectedDepartment;

  static const _departments = ['Freshman', 'Pre-Engineering', 'Others'];

  @override
  void initState() {
    super.initState();
    _isAmharic = widget.isAmharic;
  }

  String _departmentLabel(String dept) {
    if (!_isAmharic) return dept;
    switch (dept) {
      case 'Freshman':
        return 'ፍሬሽማን';
      case 'Pre-Engineering':
        return 'ፕሪ-ኢንጂነሪንግ';
      case 'Others':
        return 'ሌሎች';
      default:
        return dept;
    }
  }

  String _departmentDescription(String dept) {
    if (!_isAmharic) {
      switch (dept) {
        case 'Freshman':
          return 'First-year foundation courses';
        case 'Pre-Engineering':
          return 'Engineering preparation subjects';
        case 'Others':
          return 'Additional study areas';
        default:
          return '';
      }
    }
    switch (dept) {
      case 'Freshman':
        return 'የመጀመሪያ ዓመት ኮርሶች';
      case 'Pre-Engineering':
        return 'የኢንጂነሪንግ ዝግጅት';
      case 'Others':
        return 'ተጨማሪ የጥናት አማራጮች';
      default:
        return '';
    }
  }

  IconData _departmentIcon(String dept) {
    switch (dept) {
      case 'Freshman':
        return Icons.school_rounded;
      case 'Pre-Engineering':
        return Icons.construction_rounded;
      case 'Others':
        return Icons.account_balance_rounded;
      default:
        return Icons.school_rounded;
    }
  }

  Color _departmentColor(String dept) {
    switch (dept) {
      case 'Freshman':
        return const Color(0xFF087B50);
      case 'Pre-Engineering':
        return const Color(0xFF356B9A);
      case 'Others':
        return const Color(0xFF79508E);
      default:
        return AppColors.primary;
    }
  }

  void _startRoadmap() {
    if (_selectedDepartment == null) return;
    slideFadePush<void>(
      context,
      (_) => RoadmapScreen(
        isAmharic: _isAmharic,
        onLanguageChanged: widget.onLanguageChanged,
        department: _selectedDepartment!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(_isAmharic);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          strings.roadmapTitle,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          const ThemeToggle(),
          const SizedBox(width: 10),
          LanguageToggle(
            isAmharic: _isAmharic,
            onChanged: (value) {
              setState(() => _isAmharic = value);
              widget.onLanguageChanged?.call(value);
            },
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: AppDimensions.lg),
            Text(
              strings.roadmapEyebrow,
              style: AppTypography.caption.copyWith(
                fontWeight: FontWeight.w800,
                color: colorScheme.primary,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              strings.roadmapTitle,
              style: AppTypography.headlineMedium.copyWith(
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.xs),
            Text(
              'Pick your department to build your personalized weekly study journey.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppDimensions.xl),
            // Department cards
            Expanded(
              child: ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.md,
                ),
                itemCount: _departments.length,
                itemBuilder: (context, index) {
                  final dept = _departments[index];
                  final isSelected = _selectedDepartment == dept;
                  final color = _departmentColor(dept);
                  return _DepartmentCard(
                    key: ValueKey(dept),
                    department: dept,
                    label: _departmentLabel(dept),
                    description: _departmentDescription(dept),
                    icon: _departmentIcon(dept),
                    color: color,
                    isSelected: isSelected,
                    onTap: () => setState(() => _selectedDepartment = dept),
                  ).animate().fade(
                    duration: 400.ms,
                    delay: (index * 100).ms,
                  ).slideX(
                    begin: -0.2,
                    end: 0,
                    duration: 500.ms,
                    delay: (index * 100).ms,
                    curve: Curves.easeOutCubic,
                  );
                },
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
            // Start button
            Padding(
              padding: const EdgeInsets.all(AppDimensions.md),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: _selectedDepartment == null ? null : _startRoadmap,
                  style: FilledButton.styleFrom(
                    backgroundColor: _selectedDepartment == null
                        ? colorScheme.onSurfaceVariant.withValues(alpha: 0.3)
                        : AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                    ),
                  ),
                  child: Text(
                    _selectedDepartment == null
                        ? strings.roadmapStart
                        : 'Start ${_departmentLabel(_selectedDepartment!)} Roadmap',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
          ],
        ),
      ),
    );
  }
}

/// A selectable department card.
class _DepartmentCard extends StatelessWidget {
  const _DepartmentCard({
    super.key,
    required this.department,
    required this.label,
    required this.description,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  final String department;
  final String label;
  final String description;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.sm),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        border: Border.all(
          color: isSelected ? color.withValues(alpha: 0.5) : colorScheme.outlineVariant,
          width: isSelected ? 2 : 1,
        ),
        boxShadow: [
          if (isSelected)
            BoxShadow(
              color: color.withValues(alpha: 0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.md),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const SizedBox(width: AppDimensions.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Icon(
                    Icons.check_circle_rounded,
                    color: color,
                    size: 24,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
