import 'package:flutter/material.dart';

import '../game/constants.dart';
import '../game/game_rules.dart';
import '../game/roadmap_localization.dart';
import '../theme/roadmap_colors.dart';
import 'roadmap_icon.dart';

class RoadmapBadgesCard extends StatelessWidget {
  const RoadmapBadgesCard({
    required this.unlockedBadgeIds,
    this.isAmharic = false,
    super.key,
  });

  final Set<String> unlockedBadgeIds;
  final bool isAmharic;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final strings = RoadmapLocalization(isAmharic);
    final earnedCount = unlockedBadgeIds
        .where((id) => roadmapBadges.any((badge) => badge.id == id))
        .length;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 17),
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
              RoadmapIcon(
                name: RoadmapIconName.trophy,
                color: colors.gold,
                size: 20,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  strings.badges,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '$earnedCount/${roadmapBadges.length}',
                style: TextStyle(
                  color: colors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: roadmapBadges.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final badge = roadmapBadges[index];
                final unlocked = unlockedBadgeIds.contains(badge.id);
                final icon = _iconForBadge(badge.id);
                final circle = Container(
                  width: RoadmapUiConstants.badgeCircleSize,
                  height: RoadmapUiConstants.badgeCircleSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: unlocked
                        ? LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [colors.gold, const Color(0xFFE8981C)],
                          )
                        : null,
                    color: unlocked ? null : colors.lock,
                    border: Border.all(
                      color: unlocked ? colors.gold : colors.line,
                      width: 2,
                    ),
                    boxShadow: unlocked
                        ? [
                            BoxShadow(
                              color: const Color(0xFFB56C10)
                                  .withValues(alpha: 0.75),
                              offset: const Offset(0, 4),
                              blurRadius: 0,
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: RoadmapIcon(
                      name: icon,
                      size: 25,
                      color: unlocked ? const Color(0xFF4C3700) : colors.muted,
                    ),
                  ),
                );
                return Tooltip(
                message:
                      '${strings.badgeTitle(badge)} · ${unlocked ? strings.unlocked : strings.locked}',
                  child: Semantics(
                    label:
                        '${strings.badgeTitle(badge)}, ${unlocked ? strings.unlocked : strings.locked}',
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (unlocked)
                          circle
                        else
                          ColorFiltered(
                            colorFilter: const ColorFilter.matrix([
                              0.2126,
                              0.7152,
                              0.0722,
                              0,
                              0,
                              0.2126,
                              0.7152,
                              0.0722,
                              0,
                              0,
                              0.2126,
                              0.7152,
                              0.0722,
                              0,
                              0,
                              0,
                              0,
                              0,
                              1,
                              0,
                            ]),
                            child: circle,
                          ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: 68,
                          child: Text(
                            strings.badgeTitle(badge),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: unlocked ? colors.text : colors.muted,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

RoadmapIconName _iconForBadge(String id) => switch (id) {
  'first_step' => RoadmapIconName.map,
  'on_fire' => RoadmapIconName.flame,
  'level_2' => RoadmapIconName.trophy,
  'perfect' => RoadmapIconName.star,
  'gem_pro' => RoadmapIconName.gem,
  _ => RoadmapIconName.star,
};
