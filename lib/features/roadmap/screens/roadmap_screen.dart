import 'dart:async';
import 'dart:collection';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/course_catalog.dart';
import '../../../core/widgets/language_toggle.dart';
import '../game/chapters.dart';
import '../game/constants.dart';
import '../game/game_rules.dart';
import '../game/roadmap_localization.dart';
import '../state/roadmap_controller.dart';
import '../state/roadmap_state.dart';
import '../theme/roadmap_colors.dart';
import '../theme/roadmap_theme_data.dart';
import '../widgets/roadmap_icon.dart';
import '../widgets/roadmap_quest_card.dart';
import '../widgets/roadmap_quiz_sheet.dart';
import '../widgets/roadmap_subject_units.dart';

/// Gamified learning roadmap entry screen.
class RoadmapScreen extends ConsumerStatefulWidget {
  const RoadmapScreen({
    this.isAmharic = false,
    this.onLanguageChanged,
    this.category = 'Freshman',
    super.key,
  });

  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;
  final String category;

  @override
  ConsumerState<RoadmapScreen> createState() => _RoadmapScreenState();
}

class _RoadmapScreenState extends ConsumerState<RoadmapScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  ConfettiController? _confettiController;
  Timer? _midnightTimer;
  Timer? _toastTimer;
  Timer? _floatingXpTimer;
  OverlayEntry? _toastEntry;
  OverlayEntry? _floatingXpEntry;
  final Queue<String> _toastQueue = Queue<String>();
  bool _toastIsVisible = false;
  bool _isAmharic = false;
  String? _selectedDepartment;
  int _selectedNavIndex = 0;

  @override
  void initState() {
    super.initState();
    _isAmharic = widget.isAmharic;
    _selectedDepartment =
        courseSubjectsByDepartment.containsKey(widget.category)
        ? widget.category
        : 'Freshman';
    ref
        .read(roadmapDepartmentSelectionProvider.notifier)
        .select(_activeDepartment);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(
        milliseconds: RoadmapUiConstants.pulseAnimationMilliseconds,
      ),
    )..repeat(reverse: true);
    _scheduleMidnightRefresh();
  }

  @override
  void didUpdateWidget(covariant RoadmapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.category != widget.category &&
        courseSubjectsByDepartment.containsKey(widget.category)) {
      _selectDepartment(widget.category);
    }
  }

  void _selectDepartment(String department) {
    if (!courseSubjectsByDepartment.containsKey(department) ||
        department == _activeDepartment) {
      return;
    }
    setState(() => _selectedDepartment = department);
    ref.read(roadmapDepartmentSelectionProvider.notifier).select(department);
  }

  String get _activeDepartment =>
      _selectedDepartment ??
      (courseSubjectsByDepartment.containsKey(widget.category)
          ? widget.category
          : 'Freshman');

  String _departmentLabel(String department) {
    if (!_isAmharic) return department;
    return switch (department) {
      'Pre-Engineering' => 'ፕሪ-ኢንጂነሪንግ',
      'Others' => 'ሌሎች',
      _ => 'ፍሬሽማን',
    };
  }

  String _departmentShortLabel(String department) {
    if (_isAmharic) return _departmentLabel(department);
    return department == 'Pre-Engineering' ? 'Pre-Eng.' : department;
  }

  ConfettiController get _confetti =>
      _confettiController ??= ConfettiController(
        duration: const Duration(
          seconds: RoadmapGameConstants.confettiDurationSeconds,
        ),
      );

  void _scheduleMidnightRefresh() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(midnight.difference(now), () async {
      if (!mounted) return;
      await ref.read(roadmapControllerProvider.notifier).refreshForNewDay();
      if (mounted) _scheduleMidnightRefresh();
    });
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    _toastTimer?.cancel();
    _floatingXpTimer?.cancel();
    _toastEntry?.remove();
    _floatingXpEntry?.remove();
    _pulseController.dispose();
    _confettiController?.dispose();
    super.dispose();
  }

  bool get _animationsEnabled => !MediaQuery.disableAnimationsOf(context);

  void _queueToast(String message) {
    _toastQueue.addLast(message);
    if (!_toastIsVisible) _showNextToast();
  }

  void _showNextToast() {
    if (!mounted || _toastQueue.isEmpty) {
      _toastIsVisible = false;
      return;
    }
    _toastIsVisible = true;
    final message = _toastQueue.removeFirst();
    final colors = RoadmapColors.of(context);
    final entry = OverlayEntry(
      builder: (overlayContext) => Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: -54, end: 0),
                duration: Duration(
                  milliseconds: _animationsEnabled
                      ? RoadmapUiConstants.toastEntryMilliseconds
                      : 0,
                ),
                builder: (context, offset, child) => Transform.translate(
                  offset: Offset(0, offset),
                  child: child,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colors.text,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.card,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    _toastEntry = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
    _toastTimer = Timer(
      const Duration(
        milliseconds: RoadmapUiConstants.toastDurationMilliseconds,
      ),
      () {
        _toastEntry?.remove();
        _toastEntry = null;
        _toastIsVisible = false;
        _showNextToast();
      },
    );
  }

  void _showFloatingXp(int xp) {
    if (!_animationsEnabled || xp <= 0) return;
    _floatingXpTimer?.cancel();
    _floatingXpEntry?.remove();
    final colors = RoadmapColors.of(context);
    final entry = OverlayEntry(
      builder: (overlayContext) => Positioned(
        top: MediaQuery.sizeOf(overlayContext).height * 0.42,
        left: 0,
        right: 0,
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(
              milliseconds: RoadmapUiConstants.floatingXpDurationMilliseconds,
            ),
            builder: (context, value, child) => Opacity(
              opacity: 1 - value,
              child: Transform.translate(
                offset: Offset(
                  0,
                  -RoadmapUiConstants.floatingXpRiseDistance * value,
                ),
                child: child,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: Text(
                '+$xp XP',
                style: TextStyle(
                  color: colors.gold,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  shadows: [Shadow(color: colors.g2, blurRadius: 8)],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    _floatingXpEntry = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
    _floatingXpTimer = Timer(
      const Duration(
        milliseconds: RoadmapUiConstants.floatingXpDurationMilliseconds,
      ),
      () {
        _floatingXpEntry?.remove();
        _floatingXpEntry = null;
      },
    );
  }

  void _showComingSoon(String feature) {
    _queueToast('$feature · ${RoadmapLocalization(_isAmharic).comingSoon}');
  }

  void _openHomeDetails(String title, Widget content) {
    final colors = RoadmapColors.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: colors.muted.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: colors.text,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: RoadmapLocalization(_isAmharic).close,
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),
            content,
          ],
        ),
      ),
    );
  }

  Widget _buildHomeContent(
    RoadmapState state, {
    required bool compact,
    required bool fillHeight,
  }) {
    final strings = RoadmapLocalization(_isAmharic);
    final colors = RoadmapColors.of(context);
    final canContinue = state.currentChapter < roadmapChapters.length;
    final readyQuestCount = dailyQuests.where((quest) {
      final progress = quest.progress(
        todayXp: state.todayXp,
        todayChaptersDone: state.todayChaptersDone,
      );
      return progress >= quest.target &&
          !state.claimedQuestIds.contains(quest.id);
    }).length;

    return Column(
      mainAxisSize: fillHeight ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HeroCard(
          state: state,
          animate: _animationsEnabled,
          isAmharic: _isAmharic,
          compact: compact,
        ),
        const SizedBox(height: 12),
        _StreakCard(
          state: state,
          pulse: _pulseController,
          animate: _animationsEnabled,
          isAmharic: _isAmharic,
          compact: compact,
          onClaim: () async {
            final result = await ref
                .read(roadmapControllerProvider.notifier)
                .claimStreak();
            _handleRewardResult(
              result,
              strings.dailyReward,
              celebrate: result.success,
            );
          },
        ),
        const SizedBox(height: 12),
        _DailyGoalCard(state: state, isAmharic: _isAmharic),
        const SizedBox(height: 12),
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: canContinue ? () => _openContinueChapter(state) : null,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            icon: const RoadmapIcon(name: RoadmapIconName.play, size: 18),
            label: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                canContinue
                    ? strings.continueFromLast
                    : strings.allChaptersDone,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _HomeQuickAction(
                icon: RoadmapIconName.zap,
                title: strings.todayActivity,
                subtitle: '${state.todayXp} XP · ${state.todayChaptersDone}',
                color: colors.gold,
                onTap: () => _openHomeDetails(
                  strings.todayActivity,
                  _DailyActivityOverview(state: state, isAmharic: _isAmharic),
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _HomeQuickAction(
                icon: RoadmapIconName.target,
                title: strings.dailyQuests,
                subtitle: '$readyQuestCount ${strings.ready}',
                color: colors.g1,
                onTap: () => _openHomeDetails(
                  strings.dailyQuests,
                  RoadmapQuestCard(
                    isAmharic: _isAmharic,
                    todayXp: state.todayXp,
                    todayChaptersDone: state.todayChaptersDone,
                    claimedQuestIds: state.claimedQuestIds,
                    onClaim: (questId) async {
                      final result = await ref
                          .read(roadmapControllerProvider.notifier)
                          .claimQuest(questId: questId);
                      if (!mounted) return;
                      Navigator.of(context).pop();
                      _handleRewardResult(
                        result,
                        strings.questReward,
                        celebrate: result.success,
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _openContinueChapter(RoadmapState state) {
    if (state.currentChapter >= roadmapChapters.length) return;
    _openChapterIntro(roadmapChapters[state.currentChapter]);
  }

  Future<void> _openChapterIntro(RoadmapChapter chapter) async {
    final colors = RoadmapColors.of(context);
    final focusBeforeSheet = FocusManager.instance.primaryFocus;
    final result = await showModalBottomSheet<RoadmapActionResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => RoadmapQuizSheet(chapter: chapter, isAmharic: _isAmharic),
    );
    if (focusBeforeSheet?.canRequestFocus == true) {
      focusBeforeSheet!.requestFocus();
    }
    if (result != null) {
      final stars = ref
          .read(roadmapControllerProvider)
          .asData
          ?.value
          .starsByChapter[chapter.id];
      _onChapterCollected(result, isPerfect: stars == 3);
    }
  }

  void _onChapterCollected(
    RoadmapActionResult result, {
    required bool isPerfect,
  }) {
    if (!mounted || !result.success) return;
    if (isPerfect ||
        result.newlyUnlockedBadgeIds.isNotEmpty ||
        result.leveledUp) {
      _celebrate();
    }
    _queueToast('+${result.xpGained} XP  ·  +${result.gemsGained} gems');
    _showFloatingXp(result.xpGained);
    _showBadgeUnlocks(result.newlyUnlockedBadgeIds);
    if (result.leveledUp) _showLevelUp(result.currentLevel);
  }

  void _showBadgeUnlocks(Set<String> badgeIds) {
    for (final badgeId in badgeIds) {
      final badge = roadmapBadges.firstWhere((item) => item.id == badgeId);
      final strings = RoadmapLocalization(_isAmharic);
      _queueToast('${strings.badgeUnlocked}: ${strings.badgeTitle(badge)}');
    }
  }

  void _handleRewardResult(
    RoadmapActionResult result,
    String message, {
    bool celebrate = false,
  }) {
    if (!mounted || !result.success) return;
    if (celebrate ||
        result.newlyUnlockedBadgeIds.isNotEmpty ||
        result.leveledUp) {
      _celebrate();
    }
    _queueToast(message);
    _showFloatingXp(result.xpGained);
    _showBadgeUnlocks(result.newlyUnlockedBadgeIds);
    if (result.leveledUp) _showLevelUp(result.currentLevel);
  }

  void _celebrate() {
    if (_animationsEnabled) _confetti.play();
  }

  Future<void> _showLevelUp(int level) {
    final colors = RoadmapColors.of(context);
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: RoadmapIcon(
          name: RoadmapIconName.trophy,
          size: 42,
          color: colors.gold,
        ),
        title: Text('${RoadmapLocalization(_isAmharic).level} $level!'),
        content: Text(
          _isAmharic
              ? 'አሁን ${RoadmapLocalization(_isAmharic).rank(level)} ነዎት።'
              : 'You are now a ${rankForLevel(level)}.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(RoadmapLocalization(_isAmharic).continueLabel),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleTheme(bool isDark) async {
    final next = isDark
        ? RoadmapThemePreference.light
        : RoadmapThemePreference.dark;
    await ref.read(roadmapControllerProvider.notifier).setThemePreference(next);
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedDepartment == null) {
      _selectedDepartment =
          courseSubjectsByDepartment.containsKey(widget.category)
          ? widget.category
          : 'Freshman';
      final department = _selectedDepartment!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref
              .read(roadmapDepartmentSelectionProvider.notifier)
              .select(department);
        }
      });
    }
    final asyncState = ref.watch(roadmapControllerProvider);
    final stored = asyncState.asData?.value;
    final preference = stored?.themePreference ?? RoadmapThemePreference.system;
    final systemIsDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final isDark = switch (preference) {
      RoadmapThemePreference.system => systemIsDark,
      RoadmapThemePreference.light => false,
      RoadmapThemePreference.dark => true,
    };
    final theme = RoadmapThemeData.apply(
      Theme.of(context),
      isDark ? Brightness.dark : Brightness.light,
    );

    return Theme(
      data: theme,
      child: Builder(
        builder: (context) => asyncState.when(
          loading: () =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (error, stackTrace) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => ref.invalidate(roadmapControllerProvider),
                child: const Text('Retry loading roadmap'),
              ),
            ),
          ),
          data: (state) => _buildRoadmap(context, state, isDark),
        ),
      ),
    );
  }

  Widget _buildRoadmap(BuildContext context, RoadmapState state, bool isDark) {
    final colors = RoadmapColors.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: RoadmapLocalization(_isAmharic).back,
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const RoadmapIcon(name: RoadmapIconName.back),
            ),
            title: Row(
              children: [
                Flexible(
                  child: Text(
                    _selectedNavIndex == 0
                        ? RoadmapLocalization(_isAmharic).home
                        : RoadmapLocalization(_isAmharic).title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 7),
                PopupMenuButton<String>(
                  tooltip: _isAmharic ? 'ዲፓርትመንት ይቀይሩ' : 'Change department',
                  initialValue: _activeDepartment,
                  onSelected: _selectDepartment,
                  itemBuilder: (context) => [
                    for (final department in courseSubjectsByDepartment.keys)
                      PopupMenuItem<String>(
                        value: department,
                        child: Row(
                          children: [
                            Expanded(child: Text(_departmentLabel(department))),
                            if (department == _activeDepartment)
                              const Icon(Icons.check_rounded, size: 18),
                          ],
                        ),
                      ),
                  ],
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 132),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.school_rounded,
                          size: 15,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            _departmentShortLabel(_activeDepartment),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const Icon(Icons.keyboard_arrow_down_rounded, size: 17),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              LanguageToggle(
                compact: true,
                isAmharic: _isAmharic,
                onChanged: (value) {
                  setState(() => _isAmharic = value);
                  widget.onLanguageChanged?.call(value);
                },
              ),
              IconButton(
                tooltip: isDark
                    ? RoadmapLocalization(_isAmharic).switchToLight
                    : RoadmapLocalization(_isAmharic).switchToDark,
                onPressed: () => _toggleTheme(isDark),
                icon: RoadmapIcon(
                  name: isDark ? RoadmapIconName.sun : RoadmapIconName.moon,
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: RoadmapUiConstants.contentMaxWidth,
                ),
                child: _selectedNavIndex == 0
                    ? LayoutBuilder(
                        builder: (context, constraints) {
                          final compact = constraints.maxHeight < 620;
                          final fillHeight = constraints.maxHeight >= 580;
                          final content = SizedBox(
                            width: constraints.maxWidth,
                            height: fillHeight ? constraints.maxHeight : null,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                10,
                                20,
                                10,
                              ),
                              child: _buildHomeContent(
                                state,
                                compact: compact,
                                fillHeight: fillHeight,
                              ),
                            ),
                          );
                          if (!fillHeight) {
                            return FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.topCenter,
                              child: content,
                            );
                          }
                          return Align(
                            alignment: Alignment.topCenter,
                            child: content,
                          );
                        },
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          RoadmapUiConstants.pageHorizontalPadding,
                          8,
                          RoadmapUiConstants.pageHorizontalPadding,
                          RoadmapUiConstants.cardGap,
                        ),
                        child: RoadmapSubjectUnits(
                          key: ValueKey(_activeDepartment),
                          department: _activeDepartment,
                          isAmharic: _isAmharic,
                        ),
                      ),
              ),
            ),
          ),
          bottomNavigationBar: _RoadmapNavigation(
            isAmharic: _isAmharic,
            selectedIndex: _selectedNavIndex,
            onSelect: (index) {
              if (index == 2) {
                _showComingSoon(RoadmapLocalization(_isAmharic).activityCenter);
                return;
              }
              setState(() => _selectedNavIndex = index);
            },
          ),
        ),
        if (_animationsEnabled)
          Positioned.fill(
            child: IgnorePointer(
              child: ConfettiWidget(
                confettiController: _confetti,
                blastDirectionality: BlastDirectionality.explosive,
                shouldLoop: false,
                emissionFrequency:
                    RoadmapGameConstants.confettiEmissionFrequency,
                numberOfParticles: RoadmapGameConstants.confettiParticleCount,
                colors: [colors.g1, colors.gold, colors.orange, colors.cyan],
              ),
            ),
          ),
      ],
    );
  }
}

class _DailyGoalCard extends StatelessWidget {
  const _DailyGoalCard({required this.state, required this.isAmharic});

  final RoadmapState state;
  final bool isAmharic;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final strings = RoadmapLocalization(isAmharic);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: colors.gold.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.gold.withValues(alpha: 0.24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              RoadmapIcon(
                name: RoadmapIconName.zap,
                size: 17,
                color: colors.gold,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.xpGoal,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${state.todayXp}/50 XP',
                style: TextStyle(
                  color: colors.text,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: (state.todayXp / 50).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: colors.line,
              valueColor: AlwaysStoppedAnimation(colors.gold),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeQuickAction extends StatelessWidget {
  const _HomeQuickAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final RoadmapIconName icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          height: 78,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.24)),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: RoadmapIcon(name: icon, size: 21, color: color),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 17, color: colors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopStatChip extends StatelessWidget {
  const _TopStatChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final RoadmapIconName icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 11),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RoadmapIcon(name: icon, size: 17, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _DailyActivityOverview extends StatelessWidget {
  const _DailyActivityOverview({required this.state, required this.isAmharic});

  final RoadmapState state;
  final bool isAmharic;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final strings = RoadmapLocalization(isAmharic);
    final questsClaimed = state.claimedQuestIds
        .where((id) => dailyQuests.any((quest) => quest.id == id))
        .length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(RoadmapUiConstants.cardRadius),
        border: Border.all(color: colors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              RoadmapIcon(name: RoadmapIconName.zap, color: colors.gold),
              const SizedBox(width: 9),
              Text(
                strings.todayActivity,
                style: TextStyle(
                  color: colors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.gold.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.gold.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: colors.gold.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: RoadmapIcon(
                        name: RoadmapIconName.zap,
                        color: colors.gold,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        strings.xpEarned,
                        style: TextStyle(
                          color: colors.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${state.todayXp} XP',
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (state.todayXp / 50).clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: colors.line,
                    valueColor: AlwaysStoppedAnimation(colors.gold),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  strings.xpGoal,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: colors.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ActivityMetric(
                  icon: RoadmapIconName.book,
                  value: '${state.todayChaptersDone}',
                  label: strings.chaptersDone,
                  color: colors.g1,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActivityMetric(
                  icon: RoadmapIconName.check,
                  value: '$questsClaimed/${dailyQuests.length}',
                  label: strings.questsDone,
                  color: colors.cyan,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActivityMetric extends StatelessWidget {
  const _ActivityMetric({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final RoadmapIconName icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Row(
        children: [
          RoadmapIcon(name: icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.state,
    required this.animate,
    required this.isAmharic,
    this.compact = false,
  });

  final RoadmapState state;
  final bool animate;
  final bool isAmharic;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final strings = RoadmapLocalization(isAmharic);
    final level = state.level;
    final currentXp = state.xpInLevel;
    final progress = currentXp / RoadmapGameConstants.xpPerLevel;
    final xpRemaining = RoadmapGameConstants.xpPerLevel - currentXp;

    return ClipRRect(
      borderRadius: BorderRadius.circular(RoadmapUiConstants.cardRadius),
      child: Stack(
        children: [
          Container(
            padding: EdgeInsets.all(compact ? 16 : 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [colors.g1, colors.g2],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _XpRing(
                      level: level,
                      progress: progress,
                      animate: animate,
                      size: compact ? 56 : RoadmapUiConstants.heroRingSize,
                    ),
                    SizedBox(width: compact ? 10 : 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.journey,
                            style: TextStyle(
                              color: Color(0xFFD6F4E0),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                            ),
                          ),
                          SizedBox(height: compact ? 3 : 5),
                          Text(
                            strings.rank(level),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: compact ? 21 : 23,
                              fontWeight: FontWeight.w900,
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
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          RoadmapIcon(
                            name: RoadmapIconName.trophy,
                            size: 16,
                            color: colors.gold,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${strings.level} $level',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: compact ? 10 : 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: compact ? 7 : 9,
                    backgroundColor: Colors.white.withValues(alpha: 0.22),
                    valueColor: AlwaysStoppedAnimation<Color>(colors.gold),
                  ),
                ),
                SizedBox(height: compact ? 6 : 9),
                Row(
                  children: [
                    RoadmapIcon(
                      name: RoadmapIconName.zap,
                      size: 16,
                      color: colors.gold,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '$currentXp / ${RoadmapGameConstants.xpPerLevel} XP',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: compact ? 11 : 14,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$xpRemaining ${strings.xpToLevel} ${level + 1}',
                      style: TextStyle(
                        color: Color(0xFFD6F4E0),
                        fontSize: compact ? 9 : 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Semantics(
                      label: '${state.streak} ${strings.streakTitle}',
                      child: _TopStatChip(
                        icon: RoadmapIconName.flame,
                        label: '${state.streak}',
                        color: colors.orange,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Semantics(
                      label: '${state.gems} ${strings.gem}',
                      child: _TopStatChip(
                        icon: RoadmapIconName.gem,
                        label: '${state.gems}',
                        color: colors.cyan,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Positioned(
            top: -42,
            right: -28,
            child: _HeroDecoration(diameter: 118),
          ),
          const Positioned(
            bottom: -58,
            left: 126,
            child: _HeroDecoration(diameter: 132),
          ),
        ],
      ),
    );
  }
}

class _HeroDecoration extends StatelessWidget {
  const _HeroDecoration({required this.diameter});
  final double diameter;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.07),
      ),
    ),
  );
}

class _XpRing extends StatelessWidget {
  const _XpRing({
    required this.level,
    required this.progress,
    required this.animate,
    required this.size,
  });

  final int level;
  final double progress;
  final bool animate;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: progress),
            duration: Duration(
              milliseconds: animate
                  ? RoadmapUiConstants.ringAnimationMilliseconds
                  : 0,
            ),
            builder: (context, value, child) => CircularProgressIndicator(
              value: value,
              strokeWidth: RoadmapUiConstants.heroRingStroke,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation(Color(0xFFF5B72E)),
              strokeCap: StrokeCap.round,
            ),
          ),
          Text(
            '$level',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 19,
            ),
          ),
        ],
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({
    required this.state,
    required this.pulse,
    required this.animate,
    required this.onClaim,
    required this.isAmharic,
    this.compact = false,
  });

  final RoadmapState state;
  final Animation<double> pulse;
  final bool animate;
  final VoidCallback onClaim;
  final bool isAmharic;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final strings = RoadmapLocalization(isAmharic);
    final today = localCalendarDate(DateTime.now());
    final todayKey = localDateKey(today);
    final isClaimed = state.lastClaimDate == todayKey;
    final lastClaim = state.lastClaimDate;
    final streakStart = lastClaim == null
        ? null
        : localCalendarDate(
            DateTime.parse(lastClaim),
          ).subtract(Duration(days: state.streak > 0 ? state.streak - 1 : 0));
    final weekStart = today.subtract(Duration(days: today.weekday - 1));

    return Container(
      padding: EdgeInsets.all(compact ? 15 : 18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(RoadmapUiConstants.cardRadius),
        border: Border.all(color: colors.line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: compact ? 44 : 48,
                height: compact ? 44 : 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [colors.orange, const Color(0xFFEF4E24)],
                  ),
                  borderRadius: BorderRadius.circular(compact ? 13 : 16),
                ),
                child: const RoadmapIcon(
                  name: RoadmapIconName.flame,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: compact ? 9 : 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${state.streak} ${strings.streakTitle}',
                      style: TextStyle(
                        color: colors.text,
                        fontSize: compact ? 15 : 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      strings.streakHint,
                      style: TextStyle(color: colors.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 9 : 18),
          Row(
            children: [
              for (var dayIndex = 0; dayIndex < 7; dayIndex++) ...[
                Expanded(
                  child: _WeekdayMark(
                    day: weekStart.add(Duration(days: dayIndex)),
                    today: today,
                    streakStart: streakStart,
                    lastClaim: lastClaim,
                    isTodayClaimed: isClaimed,
                    pulse: pulse,
                    animate: animate,
                    isAmharic: isAmharic,
                  ),
                ),
                if (dayIndex < 6) const SizedBox(width: 4),
              ],
            ],
          ),
          SizedBox(height: compact ? 9 : 18),
          _ClaimButton(
            isClaimed: isClaimed,
            isAmharic: isAmharic,
            onPressed: isClaimed ? null : onClaim,
            compact: compact,
          ),
        ],
      ),
    );
  }
}

class _WeekdayMark extends StatelessWidget {
  const _WeekdayMark({
    required this.day,
    required this.today,
    required this.streakStart,
    required this.lastClaim,
    required this.isTodayClaimed,
    required this.pulse,
    required this.animate,
    required this.isAmharic,
  });

  final DateTime day;
  final DateTime today;
  final DateTime? streakStart;
  final String? lastClaim;
  final bool isTodayClaimed;
  final Animation<double> pulse;
  final bool animate;
  final bool isAmharic;

  @override
  Widget build(BuildContext context) {
    final labels = isAmharic
        ? const ['ሰ', 'ማ', 'ረ', 'ሐ', 'ዓ', 'ቅ', 'እ']
        : const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final colors = RoadmapColors.of(context);
    final dayKey = localDateKey(day);
    final hasClaimedDay =
        lastClaim != null &&
        streakStart != null &&
        dayKey.compareTo(localDateKey(streakStart!)) >= 0 &&
        dayKey.compareTo(lastClaim!) <= 0;
    final isToday =
        day.year == today.year &&
        day.month == today.month &&
        day.day == today.day;

    Widget indicator;
    if (day.weekday == DateTime.sunday) {
      indicator = Icon(
        Icons.card_giftcard_rounded,
        size: 18,
        color: hasClaimedDay ? colors.orange : colors.muted,
      );
    } else if (isToday && !isTodayClaimed && animate) {
      indicator = AnimatedBuilder(
        animation: pulse,
        builder: (context, child) =>
            Transform.scale(scale: 0.92 + pulse.value * 0.12, child: child),
        child: Icon(Icons.circle, size: 14, color: colors.gold),
      );
    } else {
      indicator = RoadmapIcon(
        name: RoadmapIconName.flame,
        size: 17,
        color: hasClaimedDay
            ? colors.orange
            : isToday
            ? colors.gold
            : colors.lock,
      );
    }

    return Column(
      children: [
        Text(
          labels[day.weekday - 1],
          style: TextStyle(
            color: colors.muted,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        SizedBox(width: 24, height: 22, child: Center(child: indicator)),
      ],
    );
  }
}

class _ClaimButton extends StatefulWidget {
  const _ClaimButton({
    required this.isClaimed,
    required this.isAmharic,
    required this.onPressed,
    this.compact = false,
  });

  final bool isClaimed;
  final bool isAmharic;
  final VoidCallback? onPressed;
  final bool compact;

  @override
  State<_ClaimButton> createState() => _ClaimButtonState();
}

class _ClaimButtonState extends State<_ClaimButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    return Semantics(
      button: true,
      enabled: !widget.isClaimed,
      label: widget.isClaimed
          ? (widget.isAmharic
                ? 'ሽልማቱ ተወስዷል፣ ነገ ይመለሱ'
                : 'Daily reward claimed, come back tomorrow')
          : (widget.isAmharic
                ? 'የዕለት ሽልማት፦ 20 XP እና 5 አልማዝ ውሰድ'
                : 'Claim 20 XP and 5 gems daily reward'),
      child: GestureDetector(
        onTapDown: widget.isClaimed
            ? null
            : (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: widget.isClaimed
            ? null
            : (_) {
                setState(() => _pressed = false);
                widget.onPressed?.call();
              },
        child: AnimatedContainer(
          constraints: BoxConstraints(
            minHeight: widget.compact ? 44 : RoadmapUiConstants.minTapTarget,
          ),
          duration: const Duration(milliseconds: 100),
          transform: Matrix4.translationValues(0, _pressed ? 3 : 0, 0),
          padding: EdgeInsets.symmetric(vertical: widget.compact ? 8 : 14),
          decoration: BoxDecoration(
            color: widget.isClaimed ? colors.lock : colors.g1,
            borderRadius: BorderRadius.circular(16),
            boxShadow: widget.isClaimed || _pressed
                ? const []
                : [
                    BoxShadow(
                      color: colors.g2,
                      offset: const Offset(0, 4),
                      blurRadius: 0,
                    ),
                  ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RoadmapIcon(
                name: widget.isClaimed
                    ? RoadmapIconName.check
                    : RoadmapIconName.gift,
                size: 18,
                color: widget.isClaimed ? colors.muted : Colors.white,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  widget.isClaimed
                      ? (widget.isAmharic
                            ? 'ተወስዷል፤ ነገ ይመለሱ'
                            : 'Claimed – come back tomorrow')
                      : (widget.isAmharic
                            ? '+20 XP እና 5 አልማዝ ውሰድ'
                            : 'Claim +20 XP and 5 gems'),
                  style: TextStyle(
                    color: widget.isClaimed ? colors.muted : Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoadmapNavigation extends StatelessWidget {
  const _RoadmapNavigation({
    required this.onSelect,
    required this.isAmharic,
    required this.selectedIndex,
  });

  final ValueChanged<int> onSelect;
  final bool isAmharic;
  final int selectedIndex;

  static const _items = [
    RoadmapIconName.home,
    RoadmapIconName.map,
    RoadmapIconName.zap,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    return SafeArea(
      top: false,
      child: Container(
        height: RoadmapUiConstants.navigationHeight,
        decoration: BoxDecoration(
          color: colors.card,
          border: Border(top: BorderSide(color: colors.line)),
        ),
        child: Row(
          children: [
            for (var index = 0; index < _items.length; index++)
              Expanded(
                child: _NavigationItem(
                  icon: _items[index],
                  label: [
                    isAmharic ? 'መነሻ' : 'Home',
                    isAmharic ? 'የትምህርት መንገድ' : 'Road Map',
                    isAmharic ? 'የእንቅስቃሴ ማዕከል' : 'Activity Center',
                  ][index],
                  selected: index == selectedIndex,
                  onTap: () => onSelect(index),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final RoadmapIconName icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final color = selected ? colors.g1 : colors.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RoadmapIcon(name: icon, size: 21, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
