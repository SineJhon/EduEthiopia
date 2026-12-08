// Department selection screen — the entry point to the gamified study roadmap.
// Students pick their department (Freshman / Pre-Engineering / Others), and
// the roadmap builds a personalized learning journey for that department.

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_dimensions.dart';
import '../../core/design/app_typography.dart';
import '../../core/course_catalog.dart';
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
    this.themeAction,
    this.onOpenThemeDebug,
    super.key,
  });

  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;
  final Widget? themeAction;
  final VoidCallback? onOpenThemeDebug;

  @override
  State<DepartmentSelectionScreen> createState() =>
      _DepartmentSelectionScreenState();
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

  int _subjectCount(String department) =>
      courseSubjectsForDepartment(department).length;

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
    final selectedLabel = _selectedDepartment == null
        ? null
        : _departmentLabel(_selectedDepartment!);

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
          if (widget.onOpenThemeDebug != null)
            IconButton(
              tooltip: 'Roadmap theme preview',
              onPressed: widget.onOpenThemeDebug,
              icon: const Icon(Icons.palette_outlined),
            ),
          widget.themeAction ?? const ThemeToggle(),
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
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.md,
                  AppDimensions.md,
                  AppDimensions.md,
                  AppDimensions.sm,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppDimensions.maxContentWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _RoadmapIntro(
                          eyebrow: strings.roadmapEyebrow,
                          title: strings.roadmapPlanLabel,
                          description: strings.roadmapIntro,
                          selectedIndex: _selectedDepartment == null
                              ? null
                              : _departments.indexOf(_selectedDepartment!) + 1,
                          total: _departments.length,
                          progressLabel: _selectedDepartment == null
                              ? strings.roadmapChooseTrack
                              : strings.roadmapTrackCount(
                                  _departments.indexOf(_selectedDepartment!) +
                                      1,
                                  _departments.length,
                                ),
                        ),
                        const SizedBox(height: AppDimensions.lg),
                        for (
                          var index = 0;
                          index < _departments.length;
                          index++
                        )
                          _DepartmentCard(
                                key: ValueKey(_departments[index]),
                                label: _departmentLabel(_departments[index]),
                                description: _departmentDescription(
                                  _departments[index],
                                ),
                                subjectCountLabel: strings.roadmapSubjectCount(
                                  _subjectCount(_departments[index]),
                                ),
                                icon: _departmentIcon(_departments[index]),
                                color: _departmentColor(_departments[index]),
                                isSelected:
                                    _selectedDepartment == _departments[index],
                                onTap: () {
                                  setState(
                                    () => _selectedDepartment =
                                        _departments[index],
                                  );
                                },
                              )
                              .animate()
                              .fade(duration: 350.ms, delay: (index * 70).ms)
                              .slideY(
                                begin: 0.08,
                                end: 0,
                                duration: 400.ms,
                                delay: (index * 70).ms,
                                curve: Curves.easeOutCubic,
                              ),
                        const SizedBox(height: AppDimensions.sm),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: _selectedDepartment == null
                              ? _SelectionHint(
                                  key: const ValueKey('hint'),
                                  text: strings.roadmapChooseTrack,
                                )
                              : _SelectionHint(
                                  key: ValueKey(_selectedDepartment),
                                  text: strings.roadmapStartDepartment(
                                    selectedLabel!,
                                  ),
                                  selected: true,
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.md,
                AppDimensions.sm,
                AppDimensions.md,
                AppDimensions.md,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppDimensions.maxContentWidth,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton.icon(
                      onPressed: _selectedDepartment == null
                          ? null
                          : _startRoadmap,
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: Text(
                        selectedLabel == null
                            ? strings.roadmapStart
                            : strings.roadmapStartDepartment(selectedLabel),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        disabledBackgroundColor: colorScheme.onSurface
                            .withValues(alpha: 0.12),
                        foregroundColor: Colors.white,
                        disabledForegroundColor: colorScheme.onSurfaceVariant
                            .withValues(alpha: 0.7),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusLg,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoadmapIntro extends StatelessWidget {
  const _RoadmapIntro({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.selectedIndex,
    required this.total,
    required this.progressLabel,
  });

  final String eyebrow;
  final String title;
  final String description;
  final int? selectedIndex;
  final int total;
  final String progressLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppDimensions.lg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorScheme.primary,
            colorScheme.primary.withValues(alpha: 0.82),
          ],
        ),
        borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                child: const Icon(
                  Icons.route_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const Spacer(),
              _ProgressPips(
                current: selectedIndex,
                total: total,
                label: progressLabel,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            eyebrow.toUpperCase(),
            style: AppTypography.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.8),
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: AppDimensions.xs),
          Text(
            title,
            style: AppTypography.headlineMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppDimensions.xs),
          Text(
            description,
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.86),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressPips extends StatelessWidget {
  const _ProgressPips({
    required this.current,
    required this.total,
    required this.label,
  });

  final int? current;
  final int total;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Row(
        children: List.generate(
          total,
          (index) => AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: current == index + 1 ? 22 : 8,
            height: 8,
            margin: const EdgeInsets.only(left: 5),
            decoration: BoxDecoration(
              color: current == index + 1
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.38),
              borderRadius: BorderRadius.circular(AppDimensions.radiusCircle),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectionHint extends StatelessWidget {
  const _SelectionHint({required this.text, this.selected, super.key});

  final String text;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          selected == true
              ? Icons.check_circle_outline_rounded
              : Icons.touch_app_rounded,
          size: 17,
          color: selected == true
              ? colorScheme.primary
              : colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: AppDimensions.xs),
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected == true
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// A selectable department card.
class _DepartmentCard extends StatelessWidget {
  const _DepartmentCard({
    super.key,
    required this.label,
    required this.description,
    required this.subjectCountLabel,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });
  final String label, description, subjectCountLabel;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(24);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: isSelected ? 0.14 : 0.045),
              blurRadius: isSelected ? 22 : 12,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Ink(
              decoration: BoxDecoration(
                color: isSelected
                    ? Color.alphaBlend(
                        color.withValues(alpha: 0.075),
                        scheme.surface,
                      )
                    : scheme.surface,
                borderRadius: radius,
                border: Border.all(
                  color: isSelected
                      ? color.withValues(alpha: 0.62)
                      : scheme.outlineVariant.withValues(alpha: 0.72),
                  width: isSelected ? 1.8 : 1,
                ),
              ),
              child: Semantics(
                button: true,
                selected: isSelected,
                label: '$label, $subjectCountLabel',
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              color.withValues(alpha: isSelected ? 0.22 : 0.13),
                              color.withValues(alpha: isSelected ? 0.10 : 0.06),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(19),
                        ),
                        child: Icon(icon, color: color, size: 29),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              label,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.3,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.09),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.menu_book_rounded,
                                    size: 13,
                                    color: color,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    subjectCountLabel,
                                    style: TextStyle(
                                      color: color,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: isSelected
                            ? Container(
                                key: const ValueKey('selected'),
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 19,
                                ),
                              )
                            : Icon(
                                key: const ValueKey('unselected'),
                                Icons.arrow_forward_rounded,
                                color: scheme.onSurfaceVariant.withValues(
                                  alpha: 0.65,
                                ),
                                size: 20,
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
