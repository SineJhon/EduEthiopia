import 'package:flutter/material.dart';

import '../game/constants.dart';
import '../game/game_rules.dart';
import '../theme/roadmap_colors.dart';
import 'roadmap_icon.dart';

class RoadmapQuestCard extends StatelessWidget {
  const RoadmapQuestCard({
    required this.todayXp,
    required this.todayChaptersDone,
    required this.claimedQuestIds,
    required this.onClaim,
    super.key,
  });

  final int todayXp;
  final int todayChaptersDone;
  final Set<String> claimedQuestIds;
  final ValueChanged<String> onClaim;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final readyCount = dailyQuests.where((quest) {
      final progress = quest.progress(
        todayXp: todayXp,
        todayChaptersDone: todayChaptersDone,
      );
      return progress >= quest.target && !claimedQuestIds.contains(quest.id);
    }).length;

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
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.gold.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: RoadmapIcon(
                  name: RoadmapIconName.target,
                  color: colors.gold,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Daily quests',
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '$readyCount ready',
                style: TextStyle(
                  color: readyCount > 0 ? colors.g1 : colors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final quest in dailyQuests) ...[
            if (quest != dailyQuests.first)
              Divider(height: RoadmapUiConstants.cardGap, color: colors.line),
            _QuestRow(
              quest: quest,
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
    required this.progress,
    required this.claimed,
    required this.onClaim,
  });

  final DailyQuestDefinition quest;
  final int progress;
  final bool claimed;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final ready = progress >= quest.target;
    final fraction = (progress / quest.target).clamp(0.0, 1.0);
    final pill = claimed
        ? RoadmapIcon(name: RoadmapIconName.check, size: 18, color: colors.g1)
        : ready
        ? TextButton(
            onPressed: onClaim,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF5A4200),
              backgroundColor: colors.gold.withValues(alpha: 0.32),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              minimumSize: const Size(
                RoadmapUiConstants.minTapTarget,
                RoadmapUiConstants.minTapTarget,
              ),
            ),
            child: Text('+${quest.gemReward} gem'),
          )
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: colors.line,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              '$progress/${quest.target}',
              style: TextStyle(
                color: colors.muted,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          );

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                quest.title,
                style: TextStyle(
                  color: colors.text,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 5,
                  backgroundColor: colors.line,
                  valueColor: AlwaysStoppedAnimation(
                    claimed
                        ? colors.g1
                        : ready
                        ? colors.gold
                        : colors.g1,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Semantics(
          button: ready && !claimed,
          label: claimed
              ? '${quest.title}, reward claimed'
              : ready
              ? 'Claim ${quest.gemReward} gems for ${quest.title}'
              : '${quest.title}, $progress of ${quest.target}',
          child: pill,
        ),
      ],
    );
  }
}
