// Gamified Study Roadmap screen.
// Shows a vertical, gated learning journey: department → week → subject →
// units → mid-term → finals. Each checkpoint must be completed in order.
// Passing a practice quiz (>=70%) unlocks the next checkpoint.

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_dimensions.dart';
import '../../core/design/app_typography.dart';
import '../../core/localization/app_strings.dart';
import '../../core/widgets/animated/page_transition.dart';
import '../../core/widgets/language_toggle.dart';
import '../../core/widgets/theme_toggle.dart';
import '../modules/learning_module_screen.dart';
import '../modules/practice/unit_selection_screen.dart';
import '../modules/practice/quiz_models.dart';
import 'department_selection_screen.dart';
import 'roadmap_models.dart';
import 'roadmap_service.dart';

/// Entry point for the gamified study roadmap.
class RoadmapScreen extends StatefulWidget {
  const RoadmapScreen({
    this.isAmharic = false,
    this.onLanguageChanged,
    required this.department,
    super.key,
  });

  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;
  final String department;

  @override
  State<RoadmapScreen> createState() => _RoadmapScreenState();
}

class _RoadmapScreenState extends State<RoadmapScreen> {
  late AppStrings _strings;
  late bool _isAmharic;

  StudyPlan _plan = StudyPlan(
    department: 'Freshman',
    currentWeek: 1,
    completedNodeIds: const {},
    quizScoresByUnit: const {},
  );
  List<RoadmapNode> _nodes = const [];
  bool _loading = true;
  int _selectedWeek = 1;

  int get _weekCount => _nodes
      .where((node) => node.type != RoadmapNodeType.finalExam)
      .fold<int>(1, (maxWeek, node) => node.week > maxWeek ? node.week : maxWeek);

  int get _currentWeek {
    for (final node in _nodes) {
      if (!_plan.completedNodeIds.contains(node.id)) {
        return node.week.clamp(1, _weekCount).toInt();
      }
    }
    return _weekCount;
  }

  RoadmapNode? get _nextNode {
    for (final node in _nodes) {
      if (_nodeStatus(node) == RoadmapNodeStatus.active) return node;
    }
    return _nodes.cast<RoadmapNode?>().firstWhere(
      (node) => node != null && !_plan.completedNodeIds.contains(node.id),
      orElse: () => null,
    );
  }

  @override
  void initState() {
    super.initState();
    _isAmharic = widget.isAmharic;
    _strings = AppStrings(_isAmharic);
    _load();
  }

  Future<void> _load() async {
    final nodes = RoadmapService.instance.buildRoadmap(widget.department);
    final plan = await RoadmapService.instance.loadPlan(widget.department);
    if (!mounted) return;
    setState(() {
      _nodes = nodes;
      _plan = plan;
      _selectedWeek = _currentWeek;
      _loading = false;
    });
  }

  /// Whether a node can be tapped right now (hard gate enforcement).
  bool _canStartNode(RoadmapNode node) {
    return RoadmapService.instance.canStartNode(node.id, _nodes, _plan);
  }

  /// Returns the current status of a node.
  RoadmapNodeStatus _nodeStatus(RoadmapNode node) {
    return RoadmapService.instance.getNodeStatus(node, _nodes, _plan);
  }

  /// Handle tapping a node: open notes or launch a practice quiz.
  void _onNodeTap(RoadmapNode node) {
    final status = _nodeStatus(node);
    if (status == RoadmapNodeStatus.locked) {
      _showLockedDialog(node);
      return;
    }
    if (status == RoadmapNodeStatus.failed) {
      _showFailedDialog(node);
      return;
    }

    switch (node.type) {
      case RoadmapNodeType.integratedNote:
        _openNotes(node);
        break;
      case RoadmapNodeType.practiceQuiz:
        _openQuiz(node);
        break;
      case RoadmapNodeType.midExam:
        _openMidExams(node);
        break;
      case RoadmapNodeType.finalExam:
        _openFinals(node);
        break;
    }
  }

  /// Open integrated study notes. On return, mark the note as completed.
  Future<void> _openNotes(RoadmapNode node) async {
    await slideFadePush<void>(
      context,
      (_) => LearningModuleScreen(
        module: LearningModule.notes,
        isAmharic: _isAmharic,
        category: widget.department,
        resumeSubject: node.subject,
        onLanguageChanged: (value) {
          setState(() => _isAmharic = value);
          widget.onLanguageChanged?.call(value);
        },
      ),
    );
    if (!mounted) return;
    _completeNode(node);
  }

  /// Open a practice quiz with hard gate enforcement. On return, record the
  /// score and unlock the next checkpoint if the student passed.
  Future<void> _openQuiz(RoadmapNode node) async {
    if (!_canStartNode(node)) {
      _showLockedDialog(node);
      return;
    }

    final result = await slideFadePush<QuizAttemptResult>(
      context,
      (_) => UnitSelectionScreen(
        subject: node.subject,
        isAmharic: _isAmharic,
        initialUnitId: node.unitId,
      ),
    );
    if (!mounted) return;
    if (result != null) _refreshAfterQuiz(node, result);
  }

  /// Reload the plan after a quiz and mark the node completed if passed.
  Future<void> _refreshAfterQuiz(RoadmapNode quizNode, QuizAttemptResult result) async {
    final plan = await RoadmapService.instance.loadPlan(widget.department);
    if (!mounted) return;

    final score = result.percentage;
    final passed = score >= RoadmapThresholds.practicePassingScore;

    if (passed) {
      final result = await RoadmapService.instance.completeNode(
        nodeId: quizNode.id,
        nodes: _nodes,
        plan: plan,
        quizPercentage: score,
      );
      if (!mounted) return;
      final leveledUp = result.plan.level > plan.level;
      setState(() {
        _plan = result.plan;
      });
      if (leveledUp) {
        _showLevelUpDialog(result.plan.level);
      } else {
        _showPassDialog(result.newBadges);
      }
    } else {
      setState(() => _plan = plan);
      _showFailDialog(score);
    }
  }

  /// Mark a node as completed (used for notes and checkpoints).
  Future<void> _completeNode(RoadmapNode node) async {
    final plan = await RoadmapService.instance.loadPlan(widget.department);
    if (!mounted) return;

    // Avoid double-completing.
    if (plan.completedNodeIds.contains(node.id)) return;

    final result = await RoadmapService.instance.completeNode(
      nodeId: node.id,
      nodes: _nodes,
      plan: plan,
    );
    if (!mounted) return;
    final leveledUp = result.plan.level > plan.level;
    setState(() {
      _plan = result.plan;
    });
    if (leveledUp) {
      _showLevelUpDialog(result.plan.level);
    } else if (result.newBadges.isNotEmpty) {
      _showBadgeEarnedDialog(result.newBadges);
    }
  }

  void _openMidExams(RoadmapNode node) async {
    await slideFadePush<void>(
      context,
      (_) => LearningModuleScreen(
        module: LearningModule.midExams,
        isAmharic: _isAmharic,
        category: widget.department,
        onLanguageChanged: (value) {
          setState(() => _isAmharic = value);
          widget.onLanguageChanged?.call(value);
        },
      ),
    );
    if (!mounted) return;
    _completeNode(node);
  }

  void _openFinals(RoadmapNode node) async {
    await slideFadePush<void>(
      context,
      (_) => LearningModuleScreen(
        module: LearningModule.finalExams,
        isAmharic: _isAmharic,
        category: widget.department,
        onLanguageChanged: (value) {
          setState(() => _isAmharic = value);
          widget.onLanguageChanged?.call(value);
        },
      ),
    );
    if (!mounted) return;
    _completeNode(node);
  }

  void _showLockedDialog(RoadmapNode node) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(_strings.roadmapLocked),
        content: Text(
          'Finish the previous checkpoint first before unlocking "${node.title}".',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showFailedDialog(RoadmapNode node) {
    final score = node.unitId != null
        ? _plan.quizScoresByUnit[node.unitId!] ?? 0
        : 0;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(_strings.roadmapFailed),
        content: Text(
          'Your last score was ${score.toStringAsFixed(0)}%. '
          'You need 70% or higher to continue. Review the notes and retry.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showPassDialog(List<RoadmapBadge> newBadges) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.celebration_rounded, color: AppColors.primary, size: 28),
            const SizedBox(width: 8),
            Expanded(child: Text(_strings.roadmapPassed)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'You passed! The next checkpoint is now unlocked.',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            if (newBadges.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                '🏆 Badge Earned!',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              ...newBadges.map((badge) => _BadgeRow(badge: badge)),
            ],
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  /// Show a dialog when a badge is earned from completing a note/checkpoint.
  void _showBadgeEarnedDialog(List<RoadmapBadge> newBadges) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.emoji_events_rounded, color: AppColors.primary, size: 28),
            const SizedBox(width: 8),
            Expanded(child: Text('Badge Earned!')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ...newBadges.map((badge) => _BadgeRow(badge: badge)),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Awesome'),
          ),
        ],
      ),
    );
  }

  /// Show a level-up celebration dialog.
  void _showLevelUpDialog(int newLevel) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        content: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.3),
              width: 2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.trending_up_rounded,
                  color: AppColors.primary,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Level Up!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'You reached Level $newLevel!',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Continue'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFailDialog(double score) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(_strings.roadmapFailed),
        content: Text(
          'You scored ${score.toStringAsFixed(0)}%. You need 70% to unlock the next checkpoint.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  /// Show reset confirmation dialog.
  void _showResetDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(_strings.roadmapReset),
        content: const Text(
          'This will erase all your roadmap progress and start over. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await RoadmapService.instance.reset(widget.department);
              if (!mounted) return;
              setState(() {
                _plan = StudyPlan(
                  department: widget.department,
                  currentWeek: 1,
                  completedNodeIds: const {},
                  quizScoresByUnit: const {},
                  xp: 0,
                  level: 1,
                  streak: 0,
                  isRoadmapStarted: false,
                );
              });
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  /// Go back to department selection.
  void _changeDepartment() {
    slideFadePushReplacement<void>(
      context,
      (_) => DepartmentSelectionScreen(
        isAmharic: _isAmharic,
        onLanguageChanged: widget.onLanguageChanged,
      ),
    );
  }

  Future<void> _checkIn() async {
    final updated = await RoadmapService.instance.checkIn(_plan);
    if (!mounted) return;
    setState(() => _plan = updated);
    if (_plan.lastStudyDate == DateTime.now().toIso8601String().split('T').first) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Daily check-in complete · +5 XP')),
      );
    }
  }

  void _editRoadmap() {
    var days = _plan.studyDaysPerWeek.toDouble();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit your roadmap'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Study days each week'),
              Slider(
                min: 1,
                max: 7,
                divisions: 6,
                label: '${days.round()} days',
                value: days,
                onChanged: (value) => setDialogState(() => days = value),
              ),
              Text(
                days.round() == 1
                    ? 'Fast pace · finish a week in one day'
                    : 'Flexible pace · ${days.round()} study days per week',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  _changeDepartment();
                },
                icon: const Icon(Icons.school_outlined),
                label: const Text('Change department'),
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  _showResetDialog();
                },
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('Reset this roadmap'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final updated = _plan.copyWith(studyDaysPerWeek: days.round());
                await RoadmapService.instance.savePlan(updated);
                if (!mounted) return;
                setState(() => _plan = updated);
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              },
              child: const Text('Save changes'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Loading...')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final colorScheme = Theme.of(context).colorScheme;
    final completedCount = _plan.completedNodeIds.length;
    final total = _nodes.length;
    final percent = total == 0 ? 0.0 : (completedCount / total) * 100;
    final weekNodes = _nodes.where((node) => node.week == _selectedWeek).toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          _strings.roadmapTitle,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          const ThemeToggle(),
          const SizedBox(width: 10),
          LanguageToggle(
            isAmharic: _isAmharic,
            onChanged: (value) {
              setState(() {
                _isAmharic = value;
                _strings = AppStrings(value);
              });
              widget.onLanguageChanged?.call(value);
            },
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Edit roadmap',
            icon: const Icon(Icons.tune_rounded),
            onPressed: _editRoadmap,
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── Header: progress + stats ─────────────────────────────────
            _buildHeader(context, colorScheme, percent, completedCount, total),
            _buildStreakCard(context),
            _buildWeekSelector(context),
            _buildContinueCard(context),

            // ── Roadmap path with visual connecting line ─────────────────
            Expanded(
              child: _nodes.isEmpty
                  ? Center(
                      child: Text(
                        'No roadmap available for ${widget.department}.',
                        style: AppTypography.bodySmall.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      itemCount: weekNodes.length,
                      itemBuilder: (context, index) {
                        final node = weekNodes[index];
                        final startsWeek = index == 0 ||
                            _nodes[index - 1].week != node.week;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (startsWeek)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppDimensions.md,
                                  AppDimensions.md,
                                  AppDimensions.md,
                                  AppDimensions.xs,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: colorScheme.primaryContainer,
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      child: Icon(
                                        Icons.calendar_view_week_rounded,
                                        size: 18,
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${_strings.roadmapWeek} ${node.week}',
                                            style: TextStyle(
                                              color: colorScheme.primary,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 1.1,
                                            ),
                                          ),
                                          Text(
                                            node.subject,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: colorScheme.onSurface,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 15,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            _RoadmapNodeTile(
                              key: ValueKey(node.id),
                              node: node,
                              status: _nodeStatus(node),
                              isCompleted: _plan.completedNodeIds.contains(node.id),
                              isLast: index == _nodes.length - 1,
                              strings: _strings,
                              onTap: () => _onNodeTap(node),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    ColorScheme colorScheme,
    double percent,
    int completed,
    int total,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colorScheme.primary, colorScheme.primary.withValues(alpha: 0.78)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(widget.department,
                    style: const TextStyle(color: Colors.white70,
                        fontWeight: FontWeight.w700)),
              ),
              Text('WEEK $_currentWeek',
                  style: const TextStyle(color: Colors.white,
                      fontWeight: FontWeight.w900, letterSpacing: 1)),
            ],
          ),
          const SizedBox(height: 8),
          Text('${percent.toStringAsFixed(0)}% complete',
              style: const TextStyle(color: Colors.white,
                  fontSize: 28, fontWeight: FontWeight.w900)),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (percent / 100).clamp(0.0, 1.0),
              minHeight: 9,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 11),
          Text('$completed of $total checkpoints · ${_plan.xp} XP · Level ${_plan.level}',
              style: const TextStyle(color: Colors.white,
                  fontWeight: FontWeight.w600, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildStreakCard(BuildContext context) {
    final today = DateTime.now();
    final todayKey = today.toIso8601String().split('T').first;
    final checkedIn = _plan.lastStudyDate == todayKey;
    final monday = today.subtract(Duration(days: today.weekday - 1));
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final scheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.65)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.local_fire_department_rounded,
                  color: Color(0xFFE7832F), size: 28),
              const SizedBox(width: 8),
              Text('${_plan.streak}', style: const TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w900)),
              const SizedBox(width: 7),
              const Text('day streak', style: TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              Text(checkedIn ? 'Checked in today' : 'Keep it going',
                  style: TextStyle(color: scheme.onSurfaceVariant,
                      fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(7, (index) {
              final date = monday.add(Duration(days: index));
              final isToday = date.day == today.day && date.month == today.month &&
                  date.year == today.year;
              final dateKey = date.toIso8601String().split('T').first;
              final isCheckedDay = _plan.lastStudyDate == dateKey;
              return Expanded(
                child: Column(
                  children: [
                    Text(labels[index], style: TextStyle(
                        color: isToday ? scheme.primary : scheme.onSurfaceVariant,
                        fontSize: 11, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isToday ? scheme.primary : scheme.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: isCheckedDay
                          ? Icon(Icons.local_fire_department_rounded,
                              size: 17, color: isToday ? Colors.white : const Color(0xFFE7832F))
                          : Text('${date.day}', style: TextStyle(
                              color: isToday ? Colors.white : scheme.onSurfaceVariant,
                              fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: checkedIn ? null : _checkIn,
              icon: Icon(checkedIn ? Icons.check_rounded : Icons.local_fire_department_rounded),
              label: Text(checkedIn ? 'Checked in' : 'Check in · +5 XP'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekSelector(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Your weeks',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900))),
            Text('${_plan.studyDaysPerWeek} study ${_plan.studyDaysPerWeek == 1 ? 'day' : 'days'}/week',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _weekCount,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final week = index + 1;
              return ChoiceChip(
                label: Text('Week $week'),
                selected: _selectedWeek == week,
                onSelected: (_) => setState(() => _selectedWeek = week),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildContinueCard(BuildContext context) {
    final node = _nextNode;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(node == null ? 'Roadmap complete' : 'Pick up where you stopped',
                    style: TextStyle(color: scheme.onPrimaryContainer,
                        fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(node?.title ?? 'You finished every checkpoint',
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: scheme.onPrimaryContainer,
                        fontSize: 15, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: node == null ? null : () => _onNodeTap(node),
            child: Text(node == null ? 'Done' : 'Continue'),
          ),
        ],
      ),
    );
  }
}

/// A single checkpoint row on the roadmap.
class _RoadmapNodeTile extends StatelessWidget {
  const _RoadmapNodeTile({
    super.key,
    required this.node,
    required this.status,
    required this.isCompleted,
    required this.isLast,
    required this.strings,
    required this.onTap,
  });

  final RoadmapNode node;
  final RoadmapNodeStatus status;
  final bool isCompleted;
  final bool isLast;
  final AppStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final accent = node.accentColor ?? colorScheme.primary;

    bool isActive;
    Color bgColor;
    Color textColor;
    IconData statusIcon;
    Color iconColor;

    if (isCompleted) {
      isActive = false;
      bgColor = accent.withValues(alpha: 0.10);
      textColor = accent;
      statusIcon = Icons.check_circle_rounded;
      iconColor = accent;
    } else if (status == RoadmapNodeStatus.active) {
      isActive = true;
      bgColor = colorScheme.primaryContainer;
      textColor = colorScheme.onPrimaryContainer;
      statusIcon = Icons.play_arrow_rounded;
      iconColor = colorScheme.onPrimaryContainer;
    } else if (status == RoadmapNodeStatus.failed) {
      isActive = true; // can retry
      bgColor = Colors.red.withValues(alpha: 0.10);
      textColor = Colors.red.shade800;
      statusIcon = Icons.cancel_rounded;
      iconColor = Colors.red.shade800;
    } else {
      isActive = false;
      bgColor = colorScheme.surfaceContainerLowest;
      textColor = colorScheme.onSurfaceVariant;
      statusIcon = Icons.lock_rounded;
      iconColor = colorScheme.onSurfaceVariant;
    }

    final canTap = isActive || isCompleted;

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppDimensions.md,
        vertical: AppDimensions.xs,
      ),
      child: Column(
        children: [
          Material(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
              onTap: canTap ? onTap : null,
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.md),
                child: Row(
                  children: [
                    // Week badge
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isActive
                            ? accent.withValues(alpha: 0.2)
                            : colorScheme.surfaceContainerLowest,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          'W${node.week}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: isActive ? accent : colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Node content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? accent.withValues(alpha: 0.15)
                                      : colorScheme.surfaceContainerLowest,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  statusIcon,
                                  color: iconColor,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      node.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                        color: textColor,
                                      ),
                                    ),
                                    if (node.description != null &&
                                        node.description!.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        node.description!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color:
                                              textColor.withValues(alpha: 0.7),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (isCompleted)
                                Icon(
                                  Icons.done_rounded,
                                  color: accent,
                                  size: 18,
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (status == RoadmapNodeStatus.active &&
                              !isCompleted)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.4),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.play_arrow_rounded,
                                    size: 12,
                                    color: accent,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    strings.roadmapActive,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: accent,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else if (isCompleted)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.done_rounded,
                                    size: 12,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    strings.roadmapCompleted,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else if (status == RoadmapNodeStatus.failed)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: Colors.red.withValues(alpha: 0.4),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.cancel_rounded,
                                    size: 12,
                                    color: Colors.red.shade800,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Retry',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.red.shade800,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerLowest,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.lock_rounded,
                                    size: 12,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    strings.roadmapLocked,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    )
        .animate()
        .fade(duration: 400.ms, delay: (indexDelay * 60).ms)
        .slideY(begin: 0.1, end: 0, duration: 500.ms, delay: (indexDelay * 60).ms);
  }

  int get indexDelay {
    // Simple deterministic delay based on node order (used for stagger).
    return 0;
  }
}

/// A single badge row in the earned badge dialog.
class _BadgeRow extends StatelessWidget {
  const _BadgeRow({required this.badge});

  final RoadmapBadge badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: badge.color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(badge.icon, color: badge.color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  badge.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                Text(
                  badge.description,
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Text(
            '+${badge.xpReward} XP',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: badge.color,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
