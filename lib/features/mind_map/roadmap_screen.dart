// Gamified Study Roadmap screen.
// Shows a vertical, gated learning journey: department → subject → units →
// mid-term → finals. Each checkpoint must be completed in order.
// Passing a practice quiz (>=70%) unlocks the next checkpoint.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter/services.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_dimensions.dart';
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
    completedNodeIds: const {},
    quizScoresByUnit: const {},
  );
  List<RoadmapNode> _nodes = const [];
  bool _loading = true;
  String? _selectedSubject;
  Timer? _midnightRefresh;

  List<String> get _subjects =>
      _nodes.map((node) => node.subject).toSet().toList();

  String get _currentSubject {
    for (final node in _nodes) {
      if (!_plan.completedNodeIds.contains(node.id)) return node.subject;
    }
    return _subjects.isEmpty ? '' : _subjects.first;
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
    _scheduleMidnightRefresh();
    _load();
  }

  void _scheduleMidnightRefresh() {
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _midnightRefresh = Timer(nextMidnight.difference(now), () {
      if (!mounted) return;
      setState(() {});
      _scheduleMidnightRefresh();
    });
  }

  @override
  void dispose() {
    _midnightRefresh?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final nodes = RoadmapService.instance.buildRoadmap(widget.department);
    final plan = await RoadmapService.instance.loadPlan(widget.department);
    if (!mounted) return;
    setState(() {
      _nodes = nodes;
      _plan = plan;
      _selectedSubject = _currentSubject;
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
      HapticFeedback.selectionClick();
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
  Future<void> _refreshAfterQuiz(
    RoadmapNode quizNode,
    QuizAttemptResult result,
  ) async {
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
            Icon(
              Icons.emoji_events_rounded,
              color: AppColors.primary,
              size: 28,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text('Badge Earned!')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [...newBadges.map((badge) => _BadgeRow(badge: badge))],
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

  /// Confirm resetting from a compact bottom sheet.
  void _showResetDialog() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _strings.roadmapReset,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              const Text(
                'This clears this department’s roadmap, XP, and streak.',
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        Navigator.of(sheetContext).pop();
                        await RoadmapService.instance.reset(widget.department);
                        if (!mounted) return;
                        setState(() {
                          _plan = StudyPlan(
                            department: widget.department,
                            completedNodeIds: const {},
                            quizScoresByUnit: const {},
                            xp: 0,
                            level: 1,
                            streak: 0,
                            isRoadmapStarted: false,
                          );
                          _selectedSubject = _currentSubject;
                        });
                      },
                      child: const Text('Reset'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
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
    if (_plan.lastStudyDate ==
        DateTime.now().toIso8601String().split('T').first) {
      return;
    }
    final updated = await RoadmapService.instance.checkIn(_plan);
    if (!mounted) return;
    setState(() => _plan = updated);
    HapticFeedback.mediumImpact();
    if (_plan.lastStudyDate ==
        DateTime.now().toIso8601String().split('T').first) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Daily check-in complete · +5 XP')),
      );
    }
  }

  void _editRoadmap() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Edit roadmap',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.school_outlined),
                title: const Text('Change department'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _changeDepartment();
                },
              ),
              ListTile(
                leading: const Icon(Icons.restart_alt_rounded),
                title: const Text('Reset roadmap'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _showResetDialog();
                },
              ),
            ],
          ),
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
    final subjectNodes = _nodes
        .where((node) => node.subject == _selectedSubject)
        .toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          _isAmharic ? 'የጥናት መንገድ' : 'Roadmap',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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
        child: ListView(
          key: const PageStorageKey<String>('roadmap-dashboard'),
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            // ── Progress, daily reward, and next checkpoint ─────────────
            _buildHeader(context, colorScheme, percent, completedCount, total),
            _buildContinueCard(context),
            _buildSubjectSelector(context),
            if (subjectNodes.isNotEmpty)
              _buildCheckpointHeading(context, subjectNodes),

            // ── Selected course checkpoints ──────────────────────────────
            if (_nodes.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text('No roadmap available for ${widget.department}'),
              )
            else
              ...subjectNodes.map(
                (node) => _RoadmapNodeTile(
                  key: ValueKey(node.id),
                  node: node,
                  status: _nodeStatus(node),
                  isCompleted: _plan.completedNodeIds.contains(node.id),
                  isLast: false,
                  strings: _strings,
                  onTap: () => _onNodeTap(node),
                ),
              ),
            _buildBadgesRow(context),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckpointHeading(
    BuildContext context,
    List<RoadmapNode> nodes,
  ) {
    final completed = nodes
        .where((node) => _plan.completedNodeIds.contains(node.id))
        .length;
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 22, 2, 8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              Icons.route_rounded,
              color: colorScheme.onPrimaryContainer,
              size: 21,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isAmharic ? 'የትምህርት መንገድ' : 'COURSE PATH',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _selectedSubject ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$completed/${nodes.length}',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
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
          colors: [
            colorScheme.primary,
            colorScheme.primary.withValues(alpha: 0.78),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.2),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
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
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.department,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      _isAmharic ? 'የጥናት ጉዞዎ' : 'YOUR LEARNING JOURNEY',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: Color(0xFFFFC26B),
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _isAmharic
                          ? '${_plan.streak} ቀን'
                          : '${_plan.streak} day streak',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  _isAmharic ? 'እድገትዎ' : 'Your progress',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${percent.toStringAsFixed(0)}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(
              begin: 0,
              end: (percent / 100).clamp(0.0, 1.0),
            ),
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 9,
                backgroundColor: Colors.white.withValues(alpha: 0.25),
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ProgressPill(
                icon: Icons.check_circle_outline_rounded,
                label: '$completed / $total',
              ),
              _ProgressPill(icon: Icons.bolt_rounded, label: '${_plan.xp} XP'),
              _ProgressPill(
                icon: Icons.workspace_premium_outlined,
                label: 'Level ${_plan.level}',
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildCheckInRow(colorScheme),
        ],
      ),
    );
  }

  Widget _buildCheckInRow(ColorScheme scheme) {
    final today = DateTime.now();
    final checkedIn =
        _plan.lastStudyDate == today.toIso8601String().split('T').first;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFFFC26B).withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: Color(0xFFFFC26B),
              size: 21,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isAmharic ? 'የዛሬ ጥናት ምልክት' : 'Daily study check-in',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isAmharic ? '+5 XP ያግኙ' : 'Earn +5 XP',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          FilledButton.tonalIcon(
            onPressed: checkedIn ? null : _checkIn,
            icon: Icon(
              checkedIn ? Icons.check_rounded : Icons.bolt_rounded,
              size: 16,
            ),
            label: Text(
              checkedIn
                  ? (_isAmharic ? 'ተጠናቋል' : 'Done')
                  : (_isAmharic ? 'ይውሰዱ' : 'Claim'),
            ),
            style: FilledButton.styleFrom(
              foregroundColor: scheme.primary,
              backgroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 38),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectSelector(BuildContext context) {
    final subjects = _subjects;
    if (subjects.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _isAmharic ? 'የትምህርት ኮርሶች' : 'Your courses',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
              Text(
                _isAmharic ? 'ለመቀየር ይንኩ' : 'Tap to switch',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: subjects.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final subject = subjects[index];
              final nodes = _nodes
                  .where((node) => node.subject == subject)
                  .toList();
              final completed = nodes
                  .where((node) => _plan.completedNodeIds.contains(node.id))
                  .length;
              return _SubjectProgressCard(
                subject: subject,
                completed: completed,
                total: nodes.length,
                selected: subject == _selectedSubject,
                onTap: () => setState(() => _selectedSubject = subject),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildContinueCard(BuildContext context) {
    final node = _nextNode;
    final colorScheme = Theme.of(context).colorScheme;
    final accent = node?.accentColor ?? colorScheme.primary;
    final title = node == null
        ? (_isAmharic ? 'ጥሩ ስራ! ጉዞውን ጨርሰዋል' : 'You did it! Journey complete')
        : node.title;
    final subtitle =
        node?.description ??
        (_isAmharic
            ? 'ሁሉንም የትምህርት ክፍሎች አጠናቀዋል።'
            : 'You have completed every checkpoint.');

    return Container(
      margin: const EdgeInsets.only(top: 14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: node == null ? null : () => _onNodeTap(node),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            color: accent,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            node == null
                                ? (_isAmharic
                                      ? 'ጉዞው ተጠናቋል'
                                      : 'JOURNEY COMPLETE')
                                : (_isAmharic ? 'ቀጣይ እርምጃ' : 'YOUR NEXT STEP'),
                            style: TextStyle(
                              color: accent,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                            ),
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                      const SizedBox(height: 13),
                      FilledButton.icon(
                        onPressed: node == null ? null : () => _onNodeTap(node),
                        icon: Icon(
                          node == null
                              ? Icons.check_rounded
                              : Icons.play_arrow_rounded,
                          size: 18,
                        ),
                        label: Text(
                          node == null
                              ? (_isAmharic ? 'ጨርሷል' : 'All done')
                              : (_isAmharic ? 'ቀጥል' : 'Continue learning'),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    node?.nodeIcon ??
                        (node == null
                            ? Icons.emoji_events_rounded
                            : Icons.play_arrow_rounded),
                    color: accent,
                    size: 28,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBadgesRow(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: AppDimensions.md),
      title: const Text(
        'Badges',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Text('${_plan.earnedBadgeIds.length} earned'),
      leading: const Icon(Icons.workspace_premium_outlined),
      children: RoadmapBadges.all.map((badge) {
        final earned = _plan.earnedBadgeIds.contains(badge.id);
        final color = earned ? badge.color : scheme.outline;
        return ListTile(
          dense: true,
          leading: Icon(badge.icon, color: color),
          title: Text(
            badge.title,
            style: TextStyle(
              color: earned ? scheme.onSurface : scheme.onSurfaceVariant,
            ),
          ),
          trailing: earned
              ? Text(
                  '+${badge.xpReward} XP',
                  style: TextStyle(color: color, fontWeight: FontWeight.w800),
                )
              : Icon(Icons.circle_outlined, color: scheme.outline),
        );
      }).toList(),
    );
  }
}

class _ProgressPill extends StatelessWidget {
  const _ProgressPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white.withValues(alpha: 0.86)),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SubjectProgressCard extends StatelessWidget {
  const _SubjectProgressCard({
    required this.subject,
    required this.completed,
    required this.total,
    required this.selected,
    required this.onTap,
  });

  final String subject;
  final int completed;
  final int total;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final progress = total == 0 ? 0.0 : completed / total;
    return Semantics(
      button: true,
      selected: selected,
      label: '$subject, $completed of $total checkpoints complete',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 205,
        decoration: BoxDecoration(
          color: selected ? colorScheme.primaryContainer : colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? colorScheme.primary.withValues(alpha: 0.55)
                : colorScheme.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: colorScheme.primary.withValues(alpha: 0.1),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        selected
                            ? Icons.menu_book_rounded
                            : Icons.auto_stories_outlined,
                        size: 17,
                        color: colorScheme.primary,
                      ),
                      const Spacer(),
                      Text(
                        '$completed/$total',
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        subject,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                            ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: colorScheme.onSurface.withValues(
                        alpha: 0.08,
                      ),
                      color: colorScheme.primary,
                    ),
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
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.md),
                    child: Row(
                      children: [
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                              color: textColor.withValues(
                                                alpha: 0.7,
                                              ),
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
                                    color: AppColors.primary.withValues(
                                      alpha: 0.1,
                                    ),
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
        .slideY(
          begin: 0.1,
          end: 0,
          duration: 500.ms,
          delay: (indexDelay * 60).ms,
        );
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
