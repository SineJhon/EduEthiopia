// Gamified Study Roadmap screen.
// Shows a vertical, gated learning journey: department → subject → units →
// mid-term → finals. Each checkpoint must be completed in order.
// Passing a practice quiz (>=70%) unlocks the next checkpoint.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/widgets/app_notification.dart';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter/services.dart';

import '../../core/design/app_colors.dart';
import '../../core/localization/app_strings.dart';
import '../../core/security/screen_capture_protection.dart';
import '../../core/widgets/animated/page_transition.dart';
import '../../core/widgets/language_toggle.dart';
import '../../core/widgets/theme_toggle.dart';
import '../access/access_lock_ui.dart';
import '../modules/communicative_english_notes_screen.dart';
import '../modules/learning_module_screen.dart';
import '../modules/practice/quiz_data.dart';
import '../modules/practice/quiz_screen.dart';
import '../modules/study_knowledge_base.dart';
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

  List<String> get _subjects => _nodes
      .where((node) => node.type != RoadmapNodeType.finalExam)
      .map((node) => node.subject)
      .toSet()
      .toList();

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

  /// Open the exact notes checkpoint. On return, mark it as completed.
  Future<void> _openNotes(RoadmapNode node) async {
    final unitId = node.unitId;
    await slideFadePush<void>(
      context,
      (_) => unitId == null
          ? CommunicativeEnglishNotesScreen(
              assetPath: StudyKnowledgeBase.notesAssetForSubject(node.subject),
              appBarTitle: node.subject,
              courseCode: 'Integrated Study Notes',
            )
          : LearningModuleScreen(
              module: LearningModule.notes,
              isAmharic: _isAmharic,
              category: widget.department,
              resumeSubject: node.subject,
              resumeUnitId: unitId,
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
    if (!isPracticeAccessFree(
      category: widget.department,
      subject: node.subject,
    )) {
      showAccessRequestSheet(
        context,
        title: node.subject,
        amount: '250 Birr',
        isAmharic: _isAmharic,
        onLanguageChanged: (value) {
          setState(() {
            _isAmharic = value;
            _strings = AppStrings(value);
          });
          widget.onLanguageChanged?.call(value);
        },
      );
      return;
    }

    final unit = quizUnitsForSubject(node.subject)
        .firstWhere((unit) => unit.unitId == node.unitId);
    final result = await slideFadePush<QuizAttemptResult>(
      context,
      (_) => QuizScreen(
        subject: node.subject,
        unit: unit,
        onCompleted: (attempt) {
          if (mounted) Navigator.of(context).pop(attempt);
        },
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

  void _openFinals(RoadmapNode node) async {
    await slideFadePush<void>(
      context,
      (_) => LearningModuleScreen(
        module: LearningModule.finalExams,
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

  void _showBadges() {
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.62,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    const Icon(Icons.workspace_premium_rounded),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isAmharic ? 'ሽልማቶች' : 'Badges',
                        style: Theme.of(sheetContext).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                    ),
                    Text(
                      '${_plan.earnedBadgeIds.length}/${RoadmapBadges.all.length}',
                      style: Theme.of(sheetContext).textTheme.labelLarge
                          ?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  itemCount: RoadmapBadges.all.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 4),
                  itemBuilder: (context, index) {
                    final badge = RoadmapBadges.all[index];
                    final earned = _plan.earnedBadgeIds.contains(badge.id);
                    final color = earned ? badge.color : scheme.outline;
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      tileColor: earned
                          ? color.withValues(alpha: 0.08)
                          : scheme.surfaceContainerLowest,
                      leading: CircleAvatar(
                        backgroundColor: color.withValues(alpha: 0.14),
                        child: Icon(badge.icon, color: color),
                      ),
                      title: Text(
                        badge.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: earned
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                      subtitle: Text(
                        badge.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: earned
                          ? Text(
                              '+${badge.xpReward} XP',
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w900,
                              ),
                            )
                          : Icon(Icons.lock_outline_rounded, color: color),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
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
      AppNotification.show(
        context,
        message: 'Daily check-in complete \u00b7 +5 XP',
        type: AppNotificationType.success,
      );
    }
  }

  void _editRoadmap() {
    final today = DateTime.now().toIso8601String().split('T').first;
    final checkedIn = _plan.lastStudyDate == today;
    final colorScheme = Theme.of(context).colorScheme;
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
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    _buildMenuStat(sheetContext, '${_plan.xp}', 'XP'),
                    _buildMenuStat(
                      sheetContext,
                      '${_plan.level}',
                      _isAmharic ? 'ደረጃ' : 'Level',
                    ),
                    _buildMenuStat(
                      sheetContext,
                      '${_plan.streak}',
                      _isAmharic ? 'ተከታታይ ቀን' : 'Day streak',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.local_fire_department_rounded),
                title: Text(_isAmharic ? 'የዛሬ ጥናት' : 'Daily check-in'),
                subtitle: Text(
                  checkedIn
                      ? (_isAmharic ? 'ዛሬ ተጠናቋል' : 'Done today')
                      : (_isAmharic ? '+5 XP ያግኙ' : 'Claim +5 XP'),
                ),
                trailing: Icon(
                  checkedIn ? Icons.check_circle_rounded : Icons.chevron_right,
                  color: checkedIn ? colorScheme.primary : null,
                ),
                enabled: !checkedIn,
                onTap: checkedIn
                    ? null
                    : () {
                        Navigator.of(sheetContext).pop();
                        _checkIn();
                      },
              ),
              ListTile(
                leading: const Icon(Icons.workspace_premium_outlined),
                title: Text(_isAmharic ? 'ሽልማቶች' : 'Badges'),
                subtitle: Text(
                  _isAmharic
                      ? '${_plan.earnedBadgeIds.length} ያገኙት'
                      : '${_plan.earnedBadgeIds.length} earned',
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _showBadges();
                },
              ),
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

  Widget _buildMenuStat(BuildContext context, String value, String label) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return ScreenCaptureProtection(
        child: Scaffold(
          appBar: AppBar(title: const Text('Loading...')),
          body: const Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final colorScheme = Theme.of(context).colorScheme;
    final completedCount = _plan.completedNodeIds.length;
    final total = _nodes.length;
    final percent = total == 0 ? 0.0 : (completedCount / total) * 100;
    final subjectNodes = _nodes
        .where((node) => node.subject == _selectedSubject)
        .toList();

    return ScreenCaptureProtection(
      child: Scaffold(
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
              // ── Progress and next checkpoint ────────────────────────────
              _buildHeader(context, colorScheme, percent, _nextNode),
              const SizedBox(height: 12),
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
                LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 10.0;
                    final columns = 1;
                    final tileWidth =
                        (constraints.maxWidth - spacing * (columns - 1)) /
                        columns;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: subjectNodes.asMap().entries.map((entry) {
                        final node = entry.value;
                        return SizedBox(
                          width: tileWidth,
                          child: _RoadmapNodeTile(
                            key: ValueKey(node.id),
                            node: node,
                            levelNumber: entry.key + 1,
                            status: _nodeStatus(node),
                            isCompleted: _plan.completedNodeIds.contains(
                              node.id,
                            ),
                            isAmharic: _isAmharic,
                            onTap: () => _onNodeTap(node),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
            ],
          ),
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
    RoadmapNode? nextNode,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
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
            color: colorScheme.primary.withValues(alpha: 0.13),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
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
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: _isAmharic
                    ? '${_plan.streak} ቀን ተከታታይ'
                    : '${_plan.streak}-day streak',
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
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
                        size: 17,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${_plan.streak}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  _isAmharic ? 'እድገትዎ' : 'Your progress',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${percent.toStringAsFixed(0)}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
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
                minHeight: 6,
                backgroundColor: Colors.white.withValues(alpha: 0.25),
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildNextStep(context, nextNode, colorScheme),
        ],
      ),
    );
  }

  Widget _buildNextStep(
    BuildContext context,
    RoadmapNode? node,
    ColorScheme colorScheme,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              node?.nodeIcon ??
                  (node == null
                      ? Icons.emoji_events_rounded
                      : Icons.play_arrow_rounded),
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  node == null
                      ? (_isAmharic ? 'ጉዞው ተጠናቋል' : 'JOURNEY COMPLETE')
                      : (_isAmharic ? 'ቀጣይ እርምጃ' : 'UP NEXT'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  node?.title ??
                      (_isAmharic
                          ? 'ሁሉንም የትምህርት ክፍሎች ጨርሰዋል'
                          : 'All checkpoints completed'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (node == null)
            const Icon(Icons.check_circle_rounded, color: Colors.white)
          else
            FilledButton(
              onPressed: () => _onNodeTap(node),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: colorScheme.primary,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                minimumSize: const Size(0, 40),
                visualDensity: VisualDensity.compact,
              ),
              child: Text(
                _isAmharic ? 'ቀጥል' : 'Continue',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showSubjectPicker(
    List<String> subjects,
    String currentSubject,
    Map<String, List<RoadmapNode>> nodesBySubject,
    Map<String, int> completedBySubject,
  ) async {
    var query = '';
    var searchReset = 0;
    final selectedSubject = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final colorScheme = Theme.of(context).colorScheme;
          final filteredSubjects = subjects
              .where(
                (subject) =>
                    subject.toLowerCase().contains(query.trim().toLowerCase()),
              )
              .toList();

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: DraggableScrollableSheet(
              initialChildSize: 0.7,
              minChildSize: 0.48,
              maxChildSize: 0.88,
              expand: false,
              builder: (context, scrollController) => Container(
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.35,
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.auto_stories_rounded,
                              color: colorScheme.onPrimaryContainer,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Text(
                              _isAmharic ? 'ኮርስ ይምረጡ' : 'Choose a course',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          IconButton(
                            tooltip: MaterialLocalizations.of(context)
                                .closeButtonTooltip,
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: TextField(
                        key: ValueKey(searchReset),
                        autofocus: true,
                        textInputAction: TextInputAction.search,
                        onChanged: (value) =>
                            setSheetState(() => query = value),
                        decoration: InputDecoration(
                          hintText: _isAmharic ? 'ኮርስ ፈልግ' : 'Search courses',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: _isAmharic ? 'አጽዳ' : 'Clear search',
                                  onPressed: () {
                                    setSheetState(() {
                                      query = '';
                                      searchReset++;
                                    });
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                ),
                          filled: true,
                          fillColor: colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.55),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: filteredSubjects.isEmpty
                          ? Center(
                              child: Text(
                                _isAmharic
                                    ? 'ምንም ኮርስ አልተገኘም'
                                    : 'No courses found',
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            )
                          : ListView.separated(
                              controller: scrollController,
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                              itemCount: filteredSubjects.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 4),
                              itemBuilder: (context, index) {
                                final subject = filteredSubjects[index];
                                final isSelected = subject == currentSubject;
                                final courseNodes = nodesBySubject[subject]!;
                                final completed =
                                    completedBySubject[subject] ?? 0;
                                return Material(
                                  animationDuration: const Duration(
                                    milliseconds: 180,
                                  ),
                                  color: isSelected
                                      ? colorScheme.primaryContainer.withValues(
                                          alpha: 0.42,
                                        )
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(14),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () =>
                                        Navigator.of(sheetContext).pop(subject),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 9,
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 30,
                                            height: 30,
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? colorScheme.primary
                                                        .withValues(alpha: 0.14)
                                                  : colorScheme
                                                        .surfaceContainerHighest,
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              Icons.menu_book_rounded,
                                              size: 16,
                                              color: isSelected
                                                  ? colorScheme.primary
                                                  : colorScheme
                                                        .onSurfaceVariant,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              subject,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: colorScheme.onSurface,
                                                fontSize: 14,
                                                fontWeight: isSelected
                                                    ? FontWeight.w800
                                                    : FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? colorScheme.primary
                                                        .withValues(alpha: 0.1)
                                                  : colorScheme
                                                        .surfaceContainerHighest,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              '$completed/${courseNodes.length}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelSmall
                                                  ?.copyWith(
                                                    color: isSelected
                                                        ? colorScheme.primary
                                                        : colorScheme
                                                              .onSurfaceVariant,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                            ),
                                          ),
                                          if (isSelected) ...[
                                            const SizedBox(width: 8),
                                            Icon(
                                              Icons.check_rounded,
                                              color: colorScheme.primary,
                                              size: 18,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (selectedSubject == null || !mounted) return;
    setState(() => _selectedSubject = selectedSubject);
  }

  Widget _buildSubjectSelector(BuildContext context) {
    final subjects = _subjects;
    if (subjects.isEmpty) return const SizedBox.shrink();
    final selectedSubject = subjects.contains(_selectedSubject)
        ? _selectedSubject!
        : subjects.first;
    final colorScheme = Theme.of(context).colorScheme;
    final nodesBySubject = {
      for (final subject in subjects)
        subject: _nodes.where((node) => node.subject == subject).toList(),
    };
    final completedBySubject = {
      for (final subject in subjects)
        subject: nodesBySubject[subject]!
            .where((node) => _plan.completedNodeIds.contains(node.id))
            .length,
    };
    final selectedNodes = nodesBySubject[selectedSubject]!;
    final completed = completedBySubject[selectedSubject] ?? 0;

    return Material(
      color: colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showSubjectPicker(
          subjects,
          selectedSubject,
          nodesBySubject,
          completedBySubject,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: colorScheme.primary.withValues(alpha: 0.18),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _isAmharic ? 'የተመረጠ ኮርስ' : 'SELECTED COURSE',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 1),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      transitionBuilder: (child, animation) =>
                          FadeTransition(opacity: animation, child: child),
                      child: Text(
                        selectedSubject,
                        key: ValueKey(selectedSubject),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$completed/${selectedNodes.length}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A compact level tile on the roadmap.
class _RoadmapNodeTile extends StatelessWidget {
  const _RoadmapNodeTile({
    super.key,
    required this.node,
    required this.levelNumber,
    required this.status,
    required this.isCompleted,
    required this.isAmharic,
    required this.onTap,
  });
  final RoadmapNode node;
  final int levelNumber;
  final RoadmapNodeStatus status;
  final bool isCompleted, isAmharic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = node.accentColor ?? scheme.primary;
    final isOpen = status == RoadmapNodeStatus.active && !isCompleted;
    final isFailed = status == RoadmapNodeStatus.failed;
    final isLocked = status == RoadmapNodeStatus.locked;
    final statusColor = isCompleted
        ? accent
        : isOpen
        ? scheme.primary
        : isFailed
        ? scheme.error
        : scheme.onSurfaceVariant;
    final statusLabel = isCompleted
        ? (isAmharic ? '?????' : 'DONE')
        : isOpen
        ? (isAmharic ? '???' : 'READY')
        : isFailed
        ? (isAmharic ? '????? ????' : 'RETRY')
        : (isAmharic ? '?????' : 'LOCKED');
    final kindLabel = switch (node.type) {
      RoadmapNodeType.integratedNote =>
        isAmharic ? '???? ?????' : 'STUDY NOTES',
      RoadmapNodeType.practiceQuiz => isAmharic ? '????' : 'PRACTICE',
      RoadmapNodeType.midExam => isAmharic ? '?? ???' : 'MID EXAM',
      RoadmapNodeType.finalExam => isAmharic ? '????? ???' : 'FINAL EXAM',
    };
    final radius = BorderRadius.circular(22);
    return Semantics(
          button: true,
          selected: isCompleted,
          label: '${node.title}, $statusLabel',
          child: Material(
            color: scheme.surface,
            borderRadius: radius,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: Ink(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  borderRadius: radius,
                  color: isOpen
                      ? Color.alphaBlend(
                          scheme.primary.withValues(alpha: 0.055),
                          scheme.surface,
                        )
                      : scheme.surface,
                  border: Border.all(
                    color: isOpen
                        ? scheme.primary.withValues(alpha: 0.34)
                        : scheme.outlineVariant.withValues(alpha: 0.72),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.shadow.withValues(alpha: 0.045),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 58,
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.11),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            node.nodeIcon ?? Icons.auto_stories_rounded,
                            color: statusColor,
                            size: 20,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            levelNumber.toString().padLeft(2, '0'),
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            kindLabel,
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 9,
                              letterSpacing: 0.85,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            node.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isLocked
                                  ? scheme.onSurfaceVariant
                                  : scheme.onSurface,
                              fontSize: 15,
                              height: 1.15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          if (node.description?.isNotEmpty == true) ...[
                            const SizedBox(height: 4),
                            Text(
                              node.description!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isCompleted
                              ? Icons.check_circle_rounded
                              : isOpen
                              ? Icons.play_circle_fill_rounded
                              : isFailed
                              ? Icons.refresh_rounded
                              : Icons.lock_rounded,
                          color: statusColor,
                          size: 22,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          statusLabel,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        )
        .animate()
        .fade(duration: 260.ms, delay: ((levelNumber - 1) * 35).ms)
        .slideX(
          begin: 0.035,
          end: 0,
          duration: 300.ms,
          curve: Curves.easeOutCubic,
        );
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
