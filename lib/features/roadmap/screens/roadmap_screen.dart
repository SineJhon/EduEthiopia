import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/chapters.dart';
import '../game/constants.dart';
import '../game/game_rules.dart';
import '../state/roadmap_controller.dart';
import '../state/roadmap_state.dart';
import '../theme/roadmap_colors.dart';
import '../theme/roadmap_theme_data.dart';
import '../widgets/roadmap_chapter_list.dart';
import '../widgets/roadmap_icon.dart';
import 'roadmap_theme_debug_screen.dart';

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
  Timer? _midnightTimer;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(
        milliseconds: RoadmapUiConstants.pulseAnimationMilliseconds,
      ),
    )..repeat(reverse: true);
    _scheduleMidnightRefresh();
  }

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
    _pulseController.dispose();
    super.dispose();
  }

  bool get _animationsEnabled => !MediaQuery.disableAnimationsOf(context);

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$feature · Coming soon')));
  }

  void _openThemeDebug() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const RoadmapThemeDebugScreen()),
    );
  }

  RoadmapIconName _iconForChapter(RoadmapChapter chapter) =>
      switch (chapter.iconName) {
        'book' => RoadmapIconName.book,
        'bulb' => RoadmapIconName.bulb,
        'flask' => RoadmapIconName.flask,
        'target' => RoadmapIconName.target,
        'heart' => RoadmapIconName.heart,
        'cap' => RoadmapIconName.cap,
        _ => RoadmapIconName.book,
      };

  Future<void> _openChapterIntro(RoadmapChapter chapter) {
    final colors = RoadmapColors.of(context);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Close chapter details',
                onPressed: () => Navigator.of(sheetContext).pop(),
                icon: const RoadmapIcon(name: RoadmapIconName.x),
              ),
            ),
            Center(
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.gold.withValues(alpha: 0.2),
                ),
                child: RoadmapIcon(
                  name: _iconForChapter(chapter),
                  size: 34,
                  color: colors.gold,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              chapter.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.text,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '${chapter.topic} · 1 quick question',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.muted),
            ),
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                _IntroRewardChip(label: 'up to +50 XP', color: colors.gold),
                _IntroRewardChip(label: '+5 gem', color: colors.cyan),
              ],
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: () {
                Navigator.of(sheetContext).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Quiz flow coming next')),
                );
              },
              child: const Text('Start chapter'),
            ),
          ],
        ),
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
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const RoadmapIcon(name: RoadmapIconName.back),
        ),
        title: const Text(
          'Roadmap',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          _TopStatChip(
            icon: RoadmapIconName.flame,
            label: '${state.streak}',
            color: colors.orange,
          ),
          const SizedBox(width: 6),
          _TopStatChip(
            icon: RoadmapIconName.gem,
            label: '${state.gems}',
            color: colors.cyan,
          ),
          IconButton(
            tooltip: 'Roadmap theme preview',
            onPressed: _openThemeDebug,
            icon: const Icon(Icons.palette_outlined),
          ),
          IconButton(
            tooltip: isDark ? 'Switch to light theme' : 'Switch to dark theme',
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                RoadmapUiConstants.pageHorizontalPadding,
                8,
                RoadmapUiConstants.pageHorizontalPadding,
                RoadmapUiConstants.cardGap,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _HeroCard(state: state, animate: _animationsEnabled),
                  const SizedBox(height: RoadmapUiConstants.cardGap),
                  _StreakCard(
                    state: state,
                    pulse: _pulseController,
                    animate: _animationsEnabled,
                    onClaim: () async {
                      final result = await ref
                          .read(roadmapControllerProvider.notifier)
                          .claimStreak();
                      if (!context.mounted || !result.success) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Daily reward claimed!')),
                      );
                    },
                  ),
                  const SizedBox(height: RoadmapUiConstants.cardGap),
                  RoadmapChapterList(
                    state: state,
                    animate: _animationsEnabled,
                    onCurrentChapter: _openChapterIntro,
                  ),
                  const SizedBox(height: RoadmapUiConstants.cardGap),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _RoadmapNavigation(
        onSelect: (index) {
          if (index == 1) return;
          _showComingSoon(const ['Home', 'Roadmap', 'Ranks', 'Profile'][index]);
        },
      ),
    );
  }
}

class _IntroRewardChip extends StatelessWidget {
  const _IntroRewardChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: RoadmapColors.of(context).text,
          fontWeight: FontWeight.w800,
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

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.state, required this.animate});

  final RoadmapState state;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final level = state.level;
    final currentXp = state.xpInLevel;
    final progress = currentXp / RoadmapGameConstants.xpPerLevel;
    final xpRemaining = RoadmapGameConstants.xpPerLevel - currentXp;

    return ClipRRect(
      borderRadius: BorderRadius.circular(RoadmapUiConstants.cardRadius),
      child: Stack(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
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
                    _XpRing(level: level, progress: progress, animate: animate),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'YOUR LEARNING JOURNEY',
                            style: TextStyle(
                              color: Color(0xFFD6F4E0),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            rankForLevel(level),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 23,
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
                            'Lv $level',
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
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 9,
                    backgroundColor: Colors.white.withValues(alpha: 0.22),
                    valueColor: AlwaysStoppedAnimation<Color>(colors.gold),
                  ),
                ),
                const SizedBox(height: 9),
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
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$xpRemaining XP to Lv ${level + 1}',
                      style: const TextStyle(
                        color: Color(0xFFD6F4E0),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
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
  });

  final int level;
  final double progress;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: RoadmapUiConstants.heroRingSize,
      height: RoadmapUiConstants.heroRingSize,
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
  });

  final RoadmapState state;
  final Animation<double> pulse;
  final bool animate;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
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
      padding: const EdgeInsets.all(18),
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
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [colors.orange, const Color(0xFFEF4E24)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const RoadmapIcon(
                  name: RoadmapIconName.flame,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${state.streak} day streak',
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Claim daily to keep it burning',
                      style: TextStyle(color: colors.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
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
                  ),
                ),
                if (dayIndex < 6) const SizedBox(width: 4),
              ],
            ],
          ),
          const SizedBox(height: 18),
          _ClaimButton(
            isClaimed: isClaimed,
            onPressed: isClaimed ? null : onClaim,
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
  });

  final DateTime day;
  final DateTime today;
  final DateTime? streakStart;
  final String? lastClaim;
  final bool isTodayClaimed;
  final Animation<double> pulse;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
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
  const _ClaimButton({required this.isClaimed, required this.onPressed});

  final bool isClaimed;
  final VoidCallback? onPressed;

  @override
  State<_ClaimButton> createState() => _ClaimButtonState();
}

class _ClaimButtonState extends State<_ClaimButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    return GestureDetector(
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
        duration: const Duration(milliseconds: 100),
        transform: Matrix4.translationValues(0, _pressed ? 3 : 0, 0),
        padding: const EdgeInsets.symmetric(vertical: 14),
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
            Text(
              widget.isClaimed
                  ? 'Claimed – come back tomorrow'
                  : 'Claim +20 XP and 5 gems',
              style: TextStyle(
                color: widget.isClaimed ? colors.muted : Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoadmapNavigation extends StatelessWidget {
  const _RoadmapNavigation({required this.onSelect});

  final ValueChanged<int> onSelect;

  static const _items = [
    (RoadmapIconName.home, 'Home'),
    (RoadmapIconName.map, 'Roadmap'),
    (RoadmapIconName.trophy, 'Ranks'),
    (RoadmapIconName.user, 'Profile'),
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
                  icon: _items[index].$1,
                  label: _items[index].$2,
                  selected: index == 1,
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
