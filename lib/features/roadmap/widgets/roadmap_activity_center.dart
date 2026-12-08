import 'package:flutter/material.dart';

import '../game/constants.dart';
import '../game/game_rules.dart';
import '../game/roadmap_localization.dart';
import '../state/roadmap_state.dart';
import '../theme/roadmap_colors.dart';
import 'roadmap_icon.dart';

class RoadmapActivityCenter extends StatelessWidget {
  const RoadmapActivityCenter({
    required this.state,
    required this.isAmharic,
    required this.onClaimQuest,
    super.key,
  });

  final RoadmapState state;
  final bool isAmharic;
  final Future<void> Function(String questId) onClaimQuest;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final strings = RoadmapLocalization(isAmharic);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final earned = roadmapBadges
        .where((badge) => state.unlockedBadgeIds.contains(badge.id))
        .toList();
    final claimedQuests = state.claimedQuestIds.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        _ActivityHero(
          state: state,
          isAmharic: isAmharic,
          earnedBadges: earned.length,
          isDark: isDark,
        ),
        const SizedBox(height: 18),
        _SectionHeading(
          icon: RoadmapIconName.zap,
          title: strings.todayActivity,
          trailing: '${state.todayXp} XP',
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _ActivityStat(
                icon: RoadmapIconName.zap,
                value: '${state.todayXp}',
                label: strings.xpEarned,
                color: colors.gold,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActivityStat(
                icon: RoadmapIconName.book,
                value: '${state.todayChaptersDone}',
                label: strings.chaptersDone,
                color: colors.cyan,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActivityStat(
                icon: RoadmapIconName.gem,
                value: '$claimedQuests',
                label: strings.questsDone,
                color: colors.g1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _SectionHeading(
          icon: RoadmapIconName.target,
          title: strings.dailyQuests,
          trailing: '$claimedQuests/${dailyQuests.length}',
        ),
        const SizedBox(height: 10),
        for (final quest in dailyQuests) ...[
          _QuestActivityTile(
            quest: quest,
            state: state,
            isAmharic: isAmharic,
            onClaim: () => onClaimQuest(quest.id),
          ),
          const SizedBox(height: 9),
        ],
        const SizedBox(height: 10),
        _SectionHeading(
          icon: RoadmapIconName.trophy,
          title: strings.badges,
          trailing: '${earned.length}/${roadmapBadges.length}',
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: roadmapBadges.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1,
          ),
          itemBuilder: (context, index) {
            final badge = roadmapBadges[index];
            return _BadgeActivityTile(
              badge: badge,
              state: state,
              isAmharic: isAmharic,
              earned: state.unlockedBadgeIds.contains(badge.id),
            );
          },
        ),
      ],
    );
  }
}

class _ActivityHero extends StatelessWidget {
  const _ActivityHero({
    required this.state,
    required this.isAmharic,
    required this.earnedBadges,
    required this.isDark,
  });

  final RoadmapState state;
  final bool isAmharic;
  final int earnedBadges;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final xpProgress = (state.xpInLevel / RoadmapGameConstants.xpPerLevel)
        .clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors.g2, colors.g1],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colors.g2.withValues(alpha: isDark ? 0.35 : 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isAmharic ? 'የእንቅስቃሴ ማጠቃለያ' : 'Your learning, in motion',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const RoadmapIcon(
                      name: RoadmapIconName.flame,
                      size: 17,
                      color: Color(0xFFFFD166),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${state.streak}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            isAmharic
                ? 'የማድረግ እድገትህን እና የሚቀጥሉ ሽልማቶችን ተመልከት'
                : 'Track your progress and see what you can earn next.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.82),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _HeroValue(
                value: '${state.xp}',
                label: 'TOTAL XP',
                icon: RoadmapIconName.zap,
              ),
              const SizedBox(width: 20),
              _HeroValue(
                value: '$earnedBadges/${roadmapBadges.length}',
                label: isAmharic ? 'ሽልማቶች' : 'BADGES',
                icon: RoadmapIconName.trophy,
              ),
              const Spacer(),
              Text(
                'LV ${state.level}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: LinearProgressIndicator(
              value: xpProgress,
              minHeight: 7,
              backgroundColor: Colors.white.withValues(alpha: 0.22),
              valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD166)),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${state.xpInLevel}/${RoadmapGameConstants.xpPerLevel} XP ${isAmharic ? 'ወደሚቀጥለው ደረጃ' : 'to next level'}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroValue extends StatelessWidget {
  const _HeroValue({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final RoadmapIconName icon;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      RoadmapIcon(name: icon, size: 17, color: const Color(0xFFFFD166)),
      const SizedBox(width: 6),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.76),
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    ],
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.icon,
    required this.title,
    this.trailing,
  });

  final RoadmapIconName icon;
  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    return Row(
      children: [
        RoadmapIcon(name: icon, size: 19, color: colors.g1),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: colors.text,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: TextStyle(
              color: colors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
      ],
    );
  }
}

class _ActivityStat extends StatelessWidget {
  const _ActivityStat({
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      constraints: const BoxConstraints(minHeight: 94),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: isDark ? 0.55 : 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RoadmapIcon(name: icon, size: 18, color: color),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: colors.text,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.muted,
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestActivityTile extends StatelessWidget {
  const _QuestActivityTile({
    required this.quest,
    required this.state,
    required this.isAmharic,
    required this.onClaim,
  });

  final DailyQuestDefinition quest;
  final RoadmapState state;
  final bool isAmharic;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final strings = RoadmapLocalization(isAmharic);
    final progress = quest.progress(
      todayXp: state.todayXp,
      todayChaptersDone: state.todayChaptersDone,
    );
    final fraction = (progress / quest.target).clamp(0.0, 1.0);
    final claimed = state.claimedQuestIds.contains(quest.id);
    final ready = progress >= quest.target && !claimed;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = ready ? colors.gold : colors.g1;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.5 : 0.25),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.25 : 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: RoadmapIcon(
              name: quest.metric == DailyQuestMetric.xp
                  ? RoadmapIconName.zap
                  : RoadmapIconName.book,
              color: accent,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.questTitle(quest),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 6,
                    backgroundColor: colors.line,
                    valueColor: AlwaysStoppedAnimation(accent),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 9),
          if (ready)
            FilledButton.tonalIcon(
              onPressed: onClaim,
              style: FilledButton.styleFrom(
                foregroundColor: colors.text,
                backgroundColor: colors.gold.withValues(alpha: 0.24),
                minimumSize: const Size(64, 42),
                padding: const EdgeInsets.symmetric(horizontal: 7),
                textStyle: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
              icon: const RoadmapIcon(name: RoadmapIconName.gem, size: 15),
              label: Text('+${quest.gemReward}'),
            )
          else
            Text(
              claimed ? strings.claimed : '$progress/${quest.target}',
              style: TextStyle(
                color: claimed ? colors.g1 : colors.muted,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
        ],
      ),
    );
  }
}

class _BadgeActivityTile extends StatelessWidget {
  const _BadgeActivityTile({
    required this.badge,
    required this.state,
    required this.isAmharic,
    required this.earned,
  });

  final BadgeDefinition badge;
  final RoadmapState state;
  final bool isAmharic;
  final bool earned;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final strings = RoadmapLocalization(isAmharic);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: () => _showBadgeDetails(context, badge, state, isAmharic, earned),
      borderRadius: BorderRadius.circular(15),
      child: Tooltip(
        message:
            '${strings.badgeTitle(badge)} · ${_badgeRequirement(badge, isAmharic)}',
        child: Container(
          decoration: BoxDecoration(
            color: earned
                ? colors.gold.withValues(alpha: isDark ? 0.16 : 0.09)
                : colors.card,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: earned ? colors.gold.withValues(alpha: 0.72) : colors.line,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 5, 4, 5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: earned
                            ? LinearGradient(
                                colors: [colors.gold, const Color(0xFFEBAE38)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              )
                            : null,
                        color: earned ? null : colors.lock,
                        border: Border.all(
                          color: earned ? colors.gold : colors.line,
                          width: 1.5,
                        ),
                        boxShadow: earned
                            ? [
                                BoxShadow(
                                  color: colors.gold.withValues(alpha: 0.22),
                                  blurRadius: 8,
                                ),
                              ]
                            : null,
                      ),
                      child: RoadmapIcon(
                        name: _badgeIcon(badge.id),
                        size: 22,
                        color: earned ? const Color(0xFF493400) : colors.muted,
                      ),
                    ),
                    if (earned)
                      Positioned(
                        right: -1,
                        bottom: -1,
                        child: Container(
                          width: 15,
                          height: 15,
                          decoration: BoxDecoration(
                            color: colors.g1,
                            shape: BoxShape.circle,
                            border: Border.all(color: colors.card, width: 1.5),
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 10,
                            color: Colors.white,
                          ),
                        ),
                      )
                    else
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: RoadmapIcon(
                          name: RoadmapIconName.lock,
                          size: 12,
                          color: colors.muted,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  strings.badgeTitle(badge),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: earned ? colors.text : colors.muted,
                    fontSize: 8,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void _showBadgeDetails(
  BuildContext context,
  BadgeDefinition badge,
  RoadmapState state,
  bool isAmharic,
  bool earned,
) {
  final colors = RoadmapColors.of(context);
  final strings = RoadmapLocalization(isAmharic);
  final progress = _badgeProgress(badge, state);
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: colors.card,
      surfaceTintColor: Colors.transparent,
      icon: Container(
        width: 62,
        height: 62,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: (earned ? colors.gold : colors.muted).withValues(alpha: 0.16),
          border: Border.all(
            color: earned ? colors.gold : colors.line,
            width: 2,
          ),
        ),
        child: Center(
          child: RoadmapIcon(
            name: _badgeIcon(badge.id),
            size: 29,
            color: earned ? colors.gold : colors.muted,
          ),
        ),
      ),
      title: Text(
        strings.badgeTitle(badge),
        textAlign: TextAlign.center,
        style: TextStyle(color: colors.text, fontWeight: FontWeight.w900),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _badgeRequirement(badge, isAmharic),
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.muted, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (earned ? colors.gold : colors.g1).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: (earned ? colors.gold : colors.g1).withValues(
                  alpha: 0.36,
                ),
              ),
            ),
            child: Column(
              children: [
                Text(
                  earned
                      ? (isAmharic ? 'ሽልማቱ ተገኝቷል' : 'BADGE EARNED')
                      : (isAmharic ? 'ለማግኘት የቀረው' : 'STILL TO ACHIEVE'),
                  style: TextStyle(
                    color: earned ? colors.gold : colors.g1,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
                if (!earned) ...[
                  const SizedBox(height: 5),
                  Text(
                    _badgeRemaining(badge, state, isAmharic),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colors.text,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 7,
                      backgroundColor: colors.line,
                      valueColor: AlwaysStoppedAnimation(colors.g1),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(strings.close),
        ),
      ],
    ),
  );
}

String _badgeRemaining(
  BadgeDefinition badge,
  RoadmapState state,
  bool isAmharic,
) {
  if (badge.requiresPerfectChapter) {
    return isAmharic
        ? 'በአንድ ፈተና 3 ኮከብ አግኝ'
        : 'Earn a perfect 3-star quiz score';
  }
  if (badge.chapterThreshold > 0) {
    final left = (badge.chapterThreshold - state.currentChapter)
        .clamp(0, badge.chapterThreshold)
        .toInt();
    return isAmharic
        ? '$left ምዕራፍ ቀርተዋል'
        : 'Complete $left more chapter${left == 1 ? '' : 's'}';
  }
  if (badge.streakThreshold > 0) {
    final left = (badge.streakThreshold - state.streak)
        .clamp(0, badge.streakThreshold)
        .toInt();
    return isAmharic
        ? '$left ተከታታይ ቀናት ቀርተዋል'
        : 'Keep your streak for $left more day${left == 1 ? '' : 's'}';
  }
  if (badge.xpThreshold > 0) {
    final left = (badge.xpThreshold - state.xp)
        .clamp(0, badge.xpThreshold)
        .toInt();
    return isAmharic ? '$left XP ቀርተዋል' : 'Earn $left more XP';
  }
  if (badge.gemThreshold > 0) {
    final left = (badge.gemThreshold - state.gems)
        .clamp(0, badge.gemThreshold)
        .toInt();
    return isAmharic ? '$left አልማዝ ቀርተዋል' : 'Collect $left more gems';
  }
  if (badge.starThreshold > 0) {
    final stars = state.starsByChapter.values.fold<int>(
      0,
      (sum, count) => sum + count,
    );
    final left = (badge.starThreshold - stars)
        .clamp(0, badge.starThreshold)
        .toInt();
    return isAmharic
        ? '$left ኮከቦች ቀርተዋል'
        : 'Earn $left more star${left == 1 ? '' : 's'}';
  }
  if (badge.perfectChapterThreshold > 0) {
    final perfect = state.starsByChapter.values
        .where((stars) => stars >= 3)
        .length;
    final left = (badge.perfectChapterThreshold - perfect)
        .clamp(0, badge.perfectChapterThreshold)
        .toInt();
    return isAmharic
        ? '$left ፍጹም ውጤቶች ቀርተዋል'
        : 'Earn perfect scores in $left more chapter${left == 1 ? '' : 's'}';
  }
  return isAmharic ? 'ትምህርትህን ቀጥል' : 'Keep learning to unlock this badge';
}

double _badgeProgress(BadgeDefinition badge, RoadmapState state) {
  final requirements = <double>[];
  if (badge.chapterThreshold > 0) {
    requirements.add(state.currentChapter / badge.chapterThreshold);
  }
  if (badge.streakThreshold > 0) {
    requirements.add(state.streak / badge.streakThreshold);
  }
  if (badge.xpThreshold > 0) {
    requirements.add(state.xp / badge.xpThreshold);
  }
  if (badge.gemThreshold > 0) {
    requirements.add(state.gems / badge.gemThreshold);
  }
  if (badge.starThreshold > 0) {
    final totalStars = state.starsByChapter.values.fold<int>(
      0,
      (sum, stars) => sum + stars,
    );
    requirements.add(totalStars / badge.starThreshold);
  }
  if (badge.perfectChapterThreshold > 0) {
    final perfectCount = state.starsByChapter.values
        .where((stars) => stars >= 3)
        .length;
    requirements.add(perfectCount / badge.perfectChapterThreshold);
  }
  if (badge.requiresPerfectChapter) {
    requirements.add(
      state.starsByChapter.values.any((stars) => stars >= 3) ? 1 : 0,
    );
  }
  if (requirements.isEmpty) return 0;
  return requirements
      .map((value) => value.clamp(0.0, 1.0))
      .reduce((a, b) => a < b ? a : b);
}

String _badgeRequirement(BadgeDefinition badge, bool isAmharic) {
  if (badge.requiresPerfectChapter) {
    return isAmharic ? 'ፍጹም ውጤት ያለውን ፈተና አልፍ' : 'Earn 3 stars on any chapter';
  }
  if (badge.starThreshold > 0) {
    return isAmharic
        ? 'ጠቅላላ ${badge.starThreshold} ኮከቦች ሰብስብ'
        : 'Collect ${badge.starThreshold} total stars';
  }
  if (badge.perfectChapterThreshold > 0) {
    return isAmharic
        ? '${badge.perfectChapterThreshold} ፍጹም ፈተናዎችን አልፍ'
        : 'Earn 3 stars in ${badge.perfectChapterThreshold} chapters';
  }
  final requirements = <String>[];
  if (badge.chapterThreshold > 0) {
    requirements.add(
      isAmharic
          ? '${badge.chapterThreshold} ምዕራፍ ጨርስ'
          : 'Complete ${badge.chapterThreshold} chapter${badge.chapterThreshold == 1 ? '' : 's'}',
    );
  }
  if (badge.streakThreshold > 0) {
    requirements.add(
      isAmharic
          ? '${badge.streakThreshold} ቀን ተከታታይ ጥናት'
          : 'Reach a ${badge.streakThreshold}-day streak',
    );
  }
  if (badge.xpThreshold > 0) {
    requirements.add('${badge.xpThreshold} XP');
  }
  if (badge.gemThreshold > 0) {
    requirements.add('${badge.gemThreshold} ${isAmharic ? 'አልማዝ' : 'gems'}');
  }
  return requirements.join(' · ');
}

RoadmapIconName _badgeIcon(String id) => switch (id) {
  'first_step' => RoadmapIconName.map,
  'on_fire' => RoadmapIconName.flame,
  'level_2' => RoadmapIconName.trophy,
  'perfect' => RoadmapIconName.star,
  'gem_pro' => RoadmapIconName.gem,
  'steady_student' => RoadmapIconName.book,
  'chapter_finisher' => RoadmapIconName.trophy,
  'week_warrior' => RoadmapIconName.flame,
  'fortnight_scholar' => RoadmapIconName.map,
  'month_master' => RoadmapIconName.trophy,
  'xp_champion' => RoadmapIconName.zap,
  'xp_legend' => RoadmapIconName.trophy,
  'gem_collector' => RoadmapIconName.gem,
  'gem_tycoon' => RoadmapIconName.gem,
  'star_collector' => RoadmapIconName.star,
  'perfect_trio' => RoadmapIconName.star,
  _ => RoadmapIconName.star,
};
