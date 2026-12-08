import 'package:flutter/material.dart';

import '../game/constants.dart';
import '../game/game_rules.dart';
import '../game/roadmap_localization.dart';
import '../theme/roadmap_colors.dart';
import 'roadmap_icon.dart';

class RoadmapQuestCard extends StatelessWidget {
  const RoadmapQuestCard({
    required this.todayXp,
    required this.todayChaptersDone,
    required this.claimedQuestIds,
    required this.onClaim,
    this.isAmharic = false,
    super.key,
  });

  final int todayXp;
  final int todayChaptersDone;
  final Set<String> claimedQuestIds;
  final ValueChanged<String> onClaim;
  final bool isAmharic;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final strings = RoadmapLocalization(isAmharic);
    final readyCount = dailyQuests.where((quest) {
      final progress = quest.progress(
        todayXp: todayXp,
        todayChaptersDone: todayChaptersDone,
      );
      return progress >= quest.target && !claimedQuestIds.contains(quest.id);
    }).length;
    final claimedCount = dailyQuests
        .where((quest) => claimedQuestIds.contains(quest.id))
        .length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: colors.line.withValues(alpha: isDark ? 0.9 : 0.85),
        ),
        boxShadow: [
          BoxShadow(
            color: colors.g2.withValues(alpha: 0.035),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: RoadmapIcon(
                  name: RoadmapIconName.target,
                  color: colors.gold,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  strings.dailyQuests,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: (readyCount > 0 ? colors.g1 : colors.muted).withValues(
                    alpha: 0.1,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RoadmapIcon(
                      name: readyCount > 0
                          ? RoadmapIconName.gift
                          : RoadmapIconName.check,
                      size: 14,
                      color: readyCount > 0 ? colors.g1 : colors.muted,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '$readyCount ${strings.ready}',
                      style: TextStyle(
                        color: readyCount > 0 ? colors.g1 : colors.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: claimedCount / dailyQuests.length,
              minHeight: 4,
              backgroundColor: colors.line,
              valueColor: AlwaysStoppedAnimation(colors.g1),
            ),
          ),
          const SizedBox(height: 12),
          for (final quest in dailyQuests) ...[
            if (quest != dailyQuests.first) const SizedBox(height: 9),
            _QuestRow(
              quest: quest,
              isAmharic: isAmharic,
              progress: quest.progress(
                todayXp: todayXp,
                todayChaptersDone: todayChaptersDone,
              ),
              claimed: claimedQuestIds.contains(quest.id),
              onClaim: () => onClaim(quest.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuestRow extends StatelessWidget {
  const _QuestRow({
    required this.quest,
    required this.isAmharic,
    required this.progress,
    required this.claimed,
    required this.onClaim,
  });

  final DailyQuestDefinition quest;
  final bool isAmharic;
  final int progress;
  final bool claimed;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final strings = RoadmapLocalization(isAmharic);
    final ready = progress >= quest.target;
    final fraction = (progress / quest.target).clamp(0.0, 1.0);
    final accent = claimed
        ? colors.g1
        : ready
        ? colors.gold
        : colors.g1;
    final questIcon = quest.metric == DailyQuestMetric.xp
        ? RoadmapIconName.zap
        : RoadmapIconName.book;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color:
            (claimed
                    ? colors.g1
                    : ready
                    ? colors.gold
                    : colors.g1)
                .withValues(alpha: isDark ? 0.15 : 0.075),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accent.withValues(
            alpha: isDark
                ? ready && !claimed
                      ? 0.82
                      : 0.4
                : ready && !claimed
                ? 0.52
                : 0.24,
          ),
          width: ready && !claimed ? 1.4 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.28 : 0.16),
              borderRadius: BorderRadius.circular(13),
            ),
            child: RoadmapIcon(name: questIcon, size: 19, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.questTitle(quest),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                          value: fraction,
                          minHeight: 6,
                          backgroundColor: colors.line,
                          valueColor: AlwaysStoppedAnimation(accent),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$progress/${quest.target}',
                      style: TextStyle(
                        color: colors.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (claimed)
            Tooltip(
              message: strings.claimed,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.g1.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: RoadmapIcon(
                  name: RoadmapIconName.check,
                  size: 18,
                  color: colors.g1,
                ),
              ),
            )
          else if (ready)
            Semantics(
              button: true,
              label:
                  '${strings.claim} ${quest.gemReward} ${strings.gem} ${strings.questTitle(quest)}',
              child: FilledButton.tonalIcon(
                onPressed: onClaim,
                icon: RoadmapIcon(
                  name: RoadmapIconName.gem,
                  size: 15,
                  color: colors.cyan,
                ),
                label: Text('${strings.claim} ${quest.gemReward}'),
                style: FilledButton.styleFrom(
                  foregroundColor: colors.text,
                  backgroundColor: colors.gold.withValues(alpha: 0.28),
                  minimumSize: const Size(62, RoadmapUiConstants.minTapTarget),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  textStyle: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
              decoration: BoxDecoration(
                color: colors.line.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(14),
              ),
              child: RoadmapIcon(
                name: RoadmapIconName.lock,
                size: 15,
                color: colors.muted,
              ),
            ),
        ],
      ),
    );
  }
}
