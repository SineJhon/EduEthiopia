// Gamified Study Roadmap screen.
// Shows a vertical, gated learning journey: department → subject → units →
// mid-term → finals. Each checkpoint must be completed in order.
// Passing a practice quiz (>=70%) unlocks the next checkpoint.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/widgets/app_notification.dart';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter/services.dart';

import '../../core/localization/app_strings.dart';
import '../../core/security/screen_capture_protection.dart';
import '../../core/widgets/animated/page_transition.dart';
import '../../core/widgets/language_toggle.dart';
import '../../core/widgets/theme_toggle.dart';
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
  String? _loadError;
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

  int _nextDailyRewardXp() {
    final today = DateTime.now().toIso8601String().split('T').first;
    final yesterday = DateTime.now()
        .subtract(const Duration(days: 1))
        .toIso8601String()
        .split('T')
        .first;
    final nextStreak = _plan.lastStudyDate == yesterday ? _plan.streak + 1 : 1;
    var reward = 5;
    if (nextStreak >= 3 && !_plan.earnedBadgeIds.contains('streak_3')) {
      reward += RoadmapBadges.streak3.xpReward;
    }
    if (nextStreak >= 7 && !_plan.earnedBadgeIds.contains('streak_7')) {
      reward += RoadmapBadges.streak7.xpReward;
    }
    return _plan.lastStudyDate == today ? 0 : reward;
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
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final nodes = RoadmapService.instance.buildRoadmap(widget.department);
      final plan = await RoadmapService.instance.loadPlan(widget.department);
      if (!mounted) return;
      setState(() {
        _nodes = nodes;
        _plan = plan;
        _selectedSubject = _currentSubject;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.toString();
        _loading = false;
      });
    }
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
      final xpGained = result.plan.xp - plan.xp;
      setState(() {
        _plan = result.plan;
      });
      HapticFeedback.mediumImpact();
      if (leveledUp) {
        _showLevelUpDialog(
          result.plan.level,
          xpGained: xpGained,
          newBadges: result.newBadges,
        );
      } else {
        _showPassDialog(result.newBadges, xpGained: xpGained);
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
    final xpGained = result.plan.xp - plan.xp;
    setState(() {
      _plan = result.plan;
    });
    HapticFeedback.mediumImpact();
    if (leveledUp) {
      _showLevelUpDialog(
        result.plan.level,
        xpGained: xpGained,
        newBadges: result.newBadges,
      );
    } else if (result.newBadges.isNotEmpty) {
      _showBadgeEarnedDialog(result.newBadges, xpGained: xpGained);
    } else {
      AppNotification.show(
        context,
        message: 'Checkpoint complete · +$xpGained XP',
        type: AppNotificationType.success,
      );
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
                    final color = earned
                        ? (Theme.of(context).brightness == Brightness.dark
                              ? Color.lerp(badge.color, Colors.white, 0.28)!
                              : badge.color)
                        : scheme.outline;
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

  void _showPassDialog(List<RoadmapBadge> newBadges, {required int xpGained}) {
    final scheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.celebration_rounded, color: scheme.primary, size: 28),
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
            const SizedBox(height: 10),
            _RewardPill(xp: xpGained),
            if (newBadges.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                '🏆 Badge Earned!',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: scheme.primary,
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
  void _showBadgeEarnedDialog(
    List<RoadmapBadge> newBadges, {
    int xpGained = 0,
  }) {
    final scheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.emoji_events_rounded, color: scheme.primary, size: 28),
            const SizedBox(width: 8),
            Expanded(child: Text('Badge Earned!')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (xpGained > 0) ...[
              _RewardPill(xp: xpGained),
              const SizedBox(height: 12),
            ],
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
  void _showLevelUpDialog(
    int newLevel, {
    required int xpGained,
    List<RoadmapBadge> newBadges = const [],
  }) {
    final scheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        scrollable: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        content: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: scheme.primary.withValues(alpha: 0.3),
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
                  color: scheme.primary.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.trending_up_rounded,
                  color: scheme.primary,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Level Up!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'You reached Level $newLevel!',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 12),
              _RewardPill(xp: xpGained),
              if (newBadges.isNotEmpty) ...[
                const SizedBox(height: 14),
                ...newBadges.map((badge) => _BadgeRow(badge: badge)),
              ],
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
    final previousPlan = _plan;
    final updated = await RoadmapService.instance.checkIn(previousPlan);
    if (!mounted) return;
    setState(() => _plan = updated);
    HapticFeedback.mediumImpact();
    final newlyEarned = RoadmapBadges.all
        .where(
          (badge) =>
              !previousPlan.earnedBadgeIds.contains(badge.id) &&
              updated.earnedBadgeIds.contains(badge.id),
        )
        .toList(growable: false);
    if (_plan.lastStudyDate ==
        DateTime.now().toIso8601String().split('T').first) {
      AppNotification.show(
        context,
        message: 'Daily quest complete · +${updated.xp - previousPlan.xp} XP',
        type: AppNotificationType.success,
      );
      final xpGained = updated.xp - previousPlan.xp;
      if (updated.level > previousPlan.level) {
        _showLevelUpDialog(
          updated.level,
          xpGained: xpGained,
          newBadges: newlyEarned,
        );
      } else if (newlyEarned.isNotEmpty) {
        _showBadgeEarnedDialog(newlyEarned, xpGained: xpGained);
      }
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
                _isAmharic ? 'የተጫዋች ሽልማቶች' : 'Player stats & rewards',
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
                      : (_isAmharic
                            ? '+${_nextDailyRewardXp()} XP ያግኙ'
                            : 'Claim +${_nextDailyRewardXp()} XP'),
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
          appBar: AppBar(title: Text(_isAmharic ? 'መንገድ ካርታ' : 'Roadmap')),
          body: const _RoadmapLoadingState(),
        ),
      );
    }

    if (_loadError != null) {
      return ScreenCaptureProtection(
        child: Scaffold(
          appBar: AppBar(title: Text(_isAmharic ? 'መንገድ ካርታ' : 'Roadmap')),
          body: _RoadmapMessageState(
            icon: Icons.cloud_off_rounded,
            title: _isAmharic ? 'መንገድ ካርታው አልተጫነም' : 'Roadmap unavailable',
            message: _isAmharic
                ? 'እባክዎ እንደገና ይሞክሩ።'
                : 'We could not load this learning path. Please try again.',
            actionLabel: _isAmharic ? 'እንደገና ሞክር' : 'Try again',
            onAction: _load,
          ),
        ),
      );
    }

    final colorScheme = Theme.of(context).colorScheme;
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
              tooltip: _isAmharic
                  ? 'ሽልማቶች እና ቅንብሮች'
                  : 'Rewards and game settings',
              icon: const Icon(Icons.emoji_events_rounded),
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
              _buildHeader(context, colorScheme),
              const SizedBox(height: 12),
              _buildSubjectSelector(context),
              // ── Selected course checkpoints ──────────────────────────────
              if (_nodes.isEmpty)
                _RoadmapMessageState(
                  icon: Icons.account_tree_outlined,
                  title: _isAmharic
                      ? 'ገና መንገድ ካርታ የለም'
                      : 'Your map is taking shape',
                  message: _isAmharic
                      ? 'ለዚህ ክፍል የትምህርት ደረጃዎች ገና አልተጨመሩም።'
                      : 'There are no learning checkpoints for ${widget.department} yet.',
                  actionLabel: _isAmharic ? 'ክፍል ምረጥ' : 'Choose department',
                  onAction: _changeDepartment,
                )
              else if (subjectNodes.isNotEmpty) ...[
                const SizedBox(height: 8),
                _buildCheckpointList(subjectNodes),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCheckpointList(List<RoadmapNode> nodes) {
    return Column(
      children: [
        for (var index = 0; index < nodes.length; index++) ...[
          _RoadmapNodeTile(
            key: ValueKey(nodes[index].id),
            node: nodes[index],
            levelNumber: index + 1,
            status: _nodeStatus(nodes[index]),
            isCompleted: _plan.completedNodeIds.contains(nodes[index].id),
            isAmharic: _isAmharic,
            onTap: () => _onNodeTap(nodes[index]),
          ),
          if (index < nodes.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildHeader(BuildContext context, ColorScheme colorScheme) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final xpIntoLevel = _plan.xp % 100;
    final today = DateTime.now().toIso8601String().split('T').first;
    final checkedInToday = _plan.lastStudyDate == today;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF0C5138), Color(0xFF082F23)]
              : const [Color(0xFF087B50), Color(0xFF075638)],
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD978).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFFFD978).withValues(alpha: 0.32),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.stars_rounded,
                      color: Color(0xFFFFD978),
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Lv ${_plan.level}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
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
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.bolt_rounded,
                color: Color(0xFFFFD978),
                size: 17,
              ),
              const SizedBox(width: 5),
              Text(
                'LEVEL ${_plan.level} XP',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                ),
              ),
              const Spacer(),
              Text(
                '$xpIntoLevel / 100 XP',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: checkedInToday
                    ? (_isAmharic ? 'የዛሬ ሽልማት ተወስዷል' : 'Daily reward collected')
                    : (_isAmharic ? 'የዛሬን ሽልማት ውሰድ' : 'Claim daily reward'),
                child: Material(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    onTap: checkedInToday ? null : _checkIn,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            checkedInToday
                                ? Icons.check_circle_rounded
                                : Icons.bolt_rounded,
                            size: 15,
                            color: checkedInToday
                                ? Colors.white.withValues(alpha: 0.76)
                                : const Color(0xFFFFD978),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            checkedInToday
                                ? (_isAmharic ? 'ተወስዷል' : 'Done')
                                : '+${_nextDailyRewardXp()} XP',
                            style: TextStyle(
                              color: Colors.white.withValues(
                                alpha: checkedInToday ? 0.76 : 1,
                              ),
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: xpIntoLevel / 100),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 5,
                backgroundColor: Colors.white.withValues(alpha: 0.18),
                color: const Color(0xFFFFD978),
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

class _RoadmapLoadingState extends StatelessWidget {
  const _RoadmapLoadingState();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final skeleton = scheme.surfaceContainerHighest.withValues(alpha: 0.72);
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          height: 132,
          decoration: BoxDecoration(
            color: skeleton,
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        const SizedBox(height: 18),
        Container(
          height: 68,
          decoration: BoxDecoration(
            color: skeleton,
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        const SizedBox(height: 24),
        for (var index = 0; index < 4; index++) ...[
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: skeleton,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  height: 104,
                  decoration: BoxDecoration(
                    color: skeleton,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _RoadmapMessageState extends StatelessWidget {
  const _RoadmapMessageState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(icon, color: scheme.primary, size: 36),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant, height: 1.45),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: Text(actionLabel),
            ),
          ],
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
    final xpReward = switch (node.type) {
      RoadmapNodeType.integratedNote => RoadmapThresholds.xpReadNote,
      RoadmapNodeType.practiceQuiz => RoadmapThresholds.xpPassQuiz,
      RoadmapNodeType.midExam => RoadmapThresholds.xpMidTerm,
      RoadmapNodeType.finalExam => RoadmapThresholds.xpFinals,
    };
    final radius = switch (node.type) {
      RoadmapNodeType.integratedNote => BorderRadius.circular(27),
      RoadmapNodeType.practiceQuiz => BorderRadius.circular(18),
      RoadmapNodeType.midExam => const BorderRadius.only(
        topLeft: Radius.circular(26),
        topRight: Radius.circular(18),
        bottomLeft: Radius.circular(18),
        bottomRight: Radius.circular(26),
      ),
      RoadmapNodeType.finalExam => BorderRadius.circular(32),
    };
    final cardColor = isOpen
        ? Color.alphaBlend(
            scheme.primary.withValues(alpha: 0.07),
            scheme.surface,
          )
        : isCompleted
        ? Color.alphaBlend(accent.withValues(alpha: 0.08), scheme.surface)
        : isFailed
        ? Color.alphaBlend(
            scheme.error.withValues(alpha: 0.055),
            scheme.surface,
          )
        : scheme.surface;
    final cardOutline = isOpen
        ? scheme.primary.withValues(alpha: 0.42)
        : isCompleted
        ? accent.withValues(alpha: 0.34)
        : isFailed
        ? scheme.error.withValues(alpha: 0.36)
        : scheme.outlineVariant.withValues(alpha: 0.72);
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
                  color: cardColor,
                  border: Border.all(color: cardOutline),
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
                            '$kindLabel · +$xpReward XP',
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
        )
        .scale(
          begin: const Offset(0.97, 0.97),
          end: const Offset(1, 1),
          duration: 260.ms,
          curve: Curves.easeOutCubic,
        );
  }
}

/// A single badge row in the earned badge dialog.
class _RewardPill extends StatelessWidget {
  const _RewardPill({required this.xp});

  final int xp;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.bolt_rounded,
            color: scheme.onSecondaryContainer,
            size: 18,
          ),
          const SizedBox(width: 5),
          Text(
            '+$xp XP EARNED',
            style: TextStyle(
              color: scheme.onSecondaryContainer,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeRow extends StatelessWidget {
  const _BadgeRow({required this.badge});

  final RoadmapBadge badge;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeColor = isDark
        ? Color.lerp(badge.color, Colors.white, 0.28)!
        : badge.color;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(badge.icon, color: badgeColor, size: 18),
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
              color: badgeColor,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
