import 'package:flutter/material.dart';

import '../../../core/design/app_dimensions.dart';
import '../../../core/security/screen_capture_protection.dart';
import '../../../core/widgets/theme_toggle.dart';
import '../../../core/widgets/animated/page_transition.dart';
import 'quiz_data.dart';
import 'quiz_progress_service.dart';
import 'quiz_screen.dart';

/// Screen shown after selecting a subject in Practice & Quiz.
class UnitSelectionScreen extends StatefulWidget {
  const UnitSelectionScreen({
    required this.subject,
    this.displayTitle,
    this.isAmharic = false,
    this.initialUnitId,
    this.onUnitSelected,
    super.key,
  });

  final String subject;
  final String? displayTitle;
  final bool isAmharic;
  final String? initialUnitId;
  final ValueChanged<String>? onUnitSelected;

  @override
  State<UnitSelectionScreen> createState() => _UnitSelectionScreenState();
}

class _UnitSelectionScreenState extends State<UnitSelectionScreen> {
  late final bool _isAmharic = widget.isAmharic;
  List<QuizUnit> _units = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final units = quizUnitsForSubject(widget.subject);
    if (!mounted) return;
    setState(() {
      _units = units;
      _loading = false;
    });
    final initialUnit = units.where(
      (unit) => unit.unitId == widget.initialUnitId,
    );
    if (initialUnit.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _launchInitialQuiz(initialUnit.first);
      });
    }
  }

  Future<void> _launchInitialQuiz(QuizUnit unit) async {
    final result = await slideFadePush<QuizAttemptResult>(
      context,
      (_) => QuizScreen(
        subject: widget.subject,
        unit: unit,
        onCompleted: (attempt) {
          if (mounted) Navigator.of(context).pop(attempt);
        },
      ),
    );
    if (mounted && result != null) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ScreenCaptureProtection(
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.displayTitle ?? widget.subject,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          actions: const [ThemeToggle(), SizedBox(width: 8)],
        ),
        body: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _units.isEmpty
              ? Center(
                  child: Text(
                    'No practice units available.',
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.md,
                    AppDimensions.sm,
                    AppDimensions.md,
                    AppDimensions.lg,
                  ),
                  itemCount: _units.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final unit = _units[index];
                    return _UnitCard(
                      unit: unit,
                      subject: widget.subject,
                      position: index + 1,
                      isAmharic: _isAmharic,
                      onUnitSelected: widget.onUnitSelected,
                      showProgress:
                          widget.subject !=
                          'Communicative English Language Skills',
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _UnitCard extends StatelessWidget {
  const _UnitCard({
    required this.unit,
    required this.subject,
    required this.position,
    required this.isAmharic,
    this.onUnitSelected,
    required this.showProgress,
  });

  final QuizUnit unit;
  final String subject;
  final int position;
  final bool isAmharic;
  final ValueChanged<String>? onUnitSelected;
  final bool showProgress;

  String _unitTitle(String title) {
    if (!isAmharic) return title;
    switch (title) {
      case 'Study Skills':
        return 'ማስታወሻዎች';
      case 'Health and Fitness':
        return 'ጤና እና ፍጥነት';
      case 'Cultural Values':
        return 'ባህላዊ ወደፊቶች';
      case 'Wildlife':
        return 'የኵር እና የተራራችን እውነት';
      case 'Population':
        return 'የህግደባችን ቁጥር';
      default:
        return title;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return FutureBuilder<UnitProgress?>(
      future: showProgress
          ? QuizProgressService.instance.getUnitProgress(unit.unitId)
          : Future<UnitProgress?>.value(null),
      builder: (context, snapshot) {
        final progress = snapshot.data;
        final hasAttempted = (progress?.attempts ?? 0) > 0;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final accent = colorScheme.primary;
        return Card(
          color: Color.lerp(colorScheme.surface, accent, isDark ? 0.09 : 0.045),
          elevation: 3,
          shadowColor: accent.withValues(alpha: isDark ? 0.14 : 0.10),
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: accent.withValues(alpha: isDark ? 0.32 : 0.22),
            ),
          ),
          child: InkWell(
            onTap: () {
              onUnitSelected?.call(unit.unitId);
              slideFadePush<void>(
                context,
                (_) => QuizScreen(subject: subject, unit: unit),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.24),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '$position',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 21,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _unitTitle(unit.title),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                height: 1.2,
                                color: colorScheme.onSurface,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${unit.totalQuestions} questions • ${unit.readingPassage != null ? 'includes reading passage' : ''}',
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                        if (showProgress &&
                            hasAttempted &&
                            progress != null) ...[
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: progress.bestPercentage / 100,
                            backgroundColor: colorScheme.surfaceContainerLow,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Best: ${progress.bestScore}/${unit.totalQuestions} (${progress.bestPercentage.toStringAsFixed(0)}%) • ${progress.attempts} attempt${progress.attempts == 1 ? '' : 's'}',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(
                        alpha: 0.55,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 17,
                      color: colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
