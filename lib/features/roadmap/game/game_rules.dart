import 'constants.dart';

/// Display state of a chapter in the ordered roadmap.
enum ChapterProgressState { done, now, locked }

ChapterProgressState chapterProgressState({
  required int chapterIndex,
  required int currentChapter,
}) {
  if (chapterIndex < 0 || currentChapter < 0) {
    throw ArgumentError('Chapter indexes must be zero or greater.');
  }
  if (chapterIndex < currentChapter) return ChapterProgressState.done;
  if (chapterIndex == currentChapter) return ChapterProgressState.now;
  return ChapterProgressState.locked;
}

int levelForXp(int xp) {
  if (xp < 0) throw ArgumentError.value(xp, 'xp', 'Must be non-negative.');
  return xp ~/ RoadmapGameConstants.xpPerLevel + 1;
}

int xpInLevel(int xp) {
  if (xp < 0) throw ArgumentError.value(xp, 'xp', 'Must be non-negative.');
  return xp % RoadmapGameConstants.xpPerLevel;
}

String rankForLevel(int level) {
  if (level < 1) {
    throw ArgumentError.value(level, 'level', 'Must be at least 1.');
  }
  return switch (level) {
    1 => 'Freshman',
    2 => 'Sophomore',
    3 => 'Junior',
    4 => 'Senior',
    _ => 'Scholar',
  };
}

class QuizScore {
  const QuizScore({required this.stars, required this.xpReward});

  final int stars;
  final int xpReward;
}

QuizScore quizScoreForWrongAnswers(int wrongAnswers) {
  if (wrongAnswers < 0) {
    throw ArgumentError.value(
      wrongAnswers,
      'wrongAnswers',
      'Must be non-negative.',
    );
  }
  final stars = wrongAnswers == 0
      ? 3
      : wrongAnswers == 1
      ? 2
      : 1;
  return QuizScore(stars: stars, xpReward: quizXpForStars(stars));
}

int quizXpForStars(int stars) {
  if (stars < 1 || stars > 3) {
    throw ArgumentError.value(stars, 'stars', 'Must be between 1 and 3.');
  }
  return RoadmapGameConstants.quizBaseXp +
      RoadmapGameConstants.quizXpPerStar * stars;
}

DateTime localCalendarDate(DateTime date) {
  final local = date.toLocal();
  return DateTime(local.year, local.month, local.day);
}

String localDateKey(DateTime date) {
  final local = localCalendarDate(date);
  final year = local.year.toString().padLeft(4, '0');
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

class StreakClaimResult {
  const StreakClaimResult({
    required this.claimed,
    required this.streak,
    required this.lastClaimDate,
    required this.xpReward,
    required this.gemReward,
  });

  final bool claimed;
  final int streak;
  final String? lastClaimDate;
  final int xpReward;
  final int gemReward;
}

StreakClaimResult claimDailyStreak({
  required int currentStreak,
  required String? lastClaimDate,
  required DateTime now,
}) {
  final today = localDateKey(now);
  if (lastClaimDate == today) {
    return StreakClaimResult(
      claimed: false,
      streak: currentStreak,
      lastClaimDate: lastClaimDate,
      xpReward: 0,
      gemReward: 0,
    );
  }

  final yesterday = localCalendarDate(now).subtract(const Duration(days: 1));
  final streak = lastClaimDate == localDateKey(yesterday)
      ? currentStreak + 1
      : 1;
  return StreakClaimResult(
    claimed: true,
    streak: streak,
    lastClaimDate: today,
    xpReward: RoadmapGameConstants.streakXpReward,
    gemReward: RoadmapGameConstants.streakGemReward,
  );
}

enum DailyQuestMetric { chapters, xp }

class DailyQuestDefinition {
  const DailyQuestDefinition({
    required this.id,
    required this.title,
    required this.metric,
    required this.target,
    required this.gemReward,
  });

  final String id;
  final String title;
  final DailyQuestMetric metric;
  final int target;
  final int gemReward;

  int progress({required int todayXp, required int todayChaptersDone}) {
    return metric == DailyQuestMetric.xp ? todayXp : todayChaptersDone;
  }
}

const dailyQuests = <DailyQuestDefinition>[
  DailyQuestDefinition(
    id: 'finish_one_chapter',
    title: 'Finish 1 chapter',
    metric: DailyQuestMetric.chapters,
    target: 1,
    gemReward: 5,
  ),
  DailyQuestDefinition(
    id: 'earn_50_xp',
    title: 'Earn 50 XP today',
    metric: DailyQuestMetric.xp,
    target: 50,
    gemReward: 10,
  ),
  DailyQuestDefinition(
    id: 'finish_two_chapters',
    title: 'Finish 2 chapters',
    metric: DailyQuestMetric.chapters,
    target: 2,
    gemReward: 15,
  ),
  DailyQuestDefinition(
    id: 'earn_100_xp',
    title: 'Earn 100 XP today',
    metric: DailyQuestMetric.xp,
    target: 100,
    gemReward: 25,
  ),
  DailyQuestDefinition(
    id: 'earn_150_xp',
    title: 'Earn 150 XP today',
    metric: DailyQuestMetric.xp,
    target: 150,
    gemReward: 40,
  ),
];

DailyQuestDefinition dailyQuestById(String id) {
  return dailyQuests.firstWhere(
    (quest) => quest.id == id,
    orElse: () => throw ArgumentError.value(id, 'id', 'Unknown daily quest.'),
  );
}

int dailyQuestProgress({
  required String questId,
  required int todayXp,
  required int todayChaptersDone,
}) {
  return dailyQuestById(questId)
      .progress(todayXp: todayXp, todayChaptersDone: todayChaptersDone);
}

class QuestClaimResult {
  QuestClaimResult({
    required this.claimed,
    required this.gemReward,
    required Set<String> claimedQuestIds,
  }) : claimedQuestIds = Set.unmodifiable(claimedQuestIds);

  final bool claimed;
  final int gemReward;
  final Set<String> claimedQuestIds;
}

QuestClaimResult claimDailyQuest({
  required String questId,
  required int todayXp,
  required int todayChaptersDone,
  required Set<String> claimedQuestIds,
}) {
  final updatedClaims = Set<String>.from(claimedQuestIds);
  final quest = dailyQuestById(questId);
  final progress = quest.progress(
    todayXp: todayXp,
    todayChaptersDone: todayChaptersDone,
  );
  final eligible = progress >= quest.target && updatedClaims.add(questId);
  return QuestClaimResult(
    claimed: eligible,
    gemReward: eligible ? quest.gemReward : 0,
    claimedQuestIds: updatedClaims,
  );
}

class BadgeDefinition {
  const BadgeDefinition({
    required this.id,
    required this.title,
    required this.chapterThreshold,
    required this.streakThreshold,
    required this.xpThreshold,
    required this.gemThreshold,
    this.starThreshold = 0,
    this.perfectChapterThreshold = 0,
    this.requiresPerfectChapter = false,
  });

  final String id;
  final String title;
  final int chapterThreshold;
  final int streakThreshold;
  final int xpThreshold;
  final int gemThreshold;
  final int starThreshold;
  final int perfectChapterThreshold;
  final bool requiresPerfectChapter;
}

const roadmapBadges = <BadgeDefinition>[
  BadgeDefinition(
    id: 'first_step',
    title: 'First step',
    chapterThreshold: 1,
    streakThreshold: 0,
    xpThreshold: 0,
    gemThreshold: 0,
  ),
  BadgeDefinition(
    id: 'on_fire',
    title: 'On fire',
    chapterThreshold: 0,
    streakThreshold: 2,
    xpThreshold: 0,
    gemThreshold: 0,
  ),
  BadgeDefinition(
    id: 'level_2',
    title: 'Level 2',
    chapterThreshold: 0,
    streakThreshold: 0,
    xpThreshold: 100,
    gemThreshold: 0,
  ),
  BadgeDefinition(
    id: 'perfect',
    title: 'Perfect',
    chapterThreshold: 0,
    streakThreshold: 0,
    xpThreshold: 0,
    gemThreshold: 0,
    requiresPerfectChapter: true,
  ),
  BadgeDefinition(
    id: 'gem_pro',
    title: 'Gem pro',
    chapterThreshold: 0,
    streakThreshold: 0,
    xpThreshold: 0,
    gemThreshold: 20,
  ),
  BadgeDefinition(
    id: 'steady_student',
    title: 'Steady Student',
    chapterThreshold: 3,
    streakThreshold: 0,
    xpThreshold: 0,
    gemThreshold: 0,
  ),
  BadgeDefinition(
    id: 'chapter_finisher',
    title: 'Chapter Finisher',
    chapterThreshold: 6,
    streakThreshold: 0,
    xpThreshold: 0,
    gemThreshold: 0,
  ),
  BadgeDefinition(
    id: 'week_warrior',
    title: 'Week Warrior',
    chapterThreshold: 0,
    streakThreshold: 7,
    xpThreshold: 0,
    gemThreshold: 0,
  ),
  BadgeDefinition(
    id: 'fortnight_scholar',
    title: 'Fortnight Scholar',
    chapterThreshold: 0,
    streakThreshold: 14,
    xpThreshold: 0,
    gemThreshold: 0,
  ),
  BadgeDefinition(
    id: 'month_master',
    title: 'Month Master',
    chapterThreshold: 0,
    streakThreshold: 30,
    xpThreshold: 0,
    gemThreshold: 0,
  ),
  BadgeDefinition(
    id: 'xp_champion',
    title: 'XP Champion',
    chapterThreshold: 0,
    streakThreshold: 0,
    xpThreshold: 250,
    gemThreshold: 0,
  ),
  BadgeDefinition(
    id: 'xp_legend',
    title: 'XP Legend',
    chapterThreshold: 0,
    streakThreshold: 0,
    xpThreshold: 500,
    gemThreshold: 0,
  ),
  BadgeDefinition(
    id: 'gem_collector',
    title: 'Gem Collector',
    chapterThreshold: 0,
    streakThreshold: 0,
    xpThreshold: 0,
    gemThreshold: 50,
  ),
  BadgeDefinition(
    id: 'gem_tycoon',
    title: 'Gem Tycoon',
    chapterThreshold: 0,
    streakThreshold: 0,
    xpThreshold: 0,
    gemThreshold: 150,
  ),
  BadgeDefinition(
    id: 'star_collector',
    title: 'Star Collector',
    chapterThreshold: 0,
    streakThreshold: 0,
    xpThreshold: 0,
    gemThreshold: 0,
    starThreshold: 12,
  ),
  BadgeDefinition(
    id: 'perfect_trio',
    title: 'Perfect Trio',
    chapterThreshold: 0,
    streakThreshold: 0,
    xpThreshold: 0,
    gemThreshold: 0,
    perfectChapterThreshold: 3,
  ),
];

Set<String> unlockedRoadmapBadges({
  required int chaptersDone,
  required int streak,
  required int xp,
  required int gems,
  required Map<String, int> starsByChapter,
}) {
  final hasPerfectChapter = starsByChapter.values.any((stars) => stars >= 3);
  final totalStars = starsByChapter.values.fold<int>(
    0,
    (sum, stars) => sum + stars,
  );
  final perfectChapters = starsByChapter.values
      .where((stars) => stars >= 3)
      .length;
  return Set.unmodifiable(
    roadmapBadges
        .where(
          (badge) =>
              chaptersDone >= badge.chapterThreshold &&
              streak >= badge.streakThreshold &&
              xp >= badge.xpThreshold &&
              gems >= badge.gemThreshold &&
              totalStars >= badge.starThreshold &&
              perfectChapters >= badge.perfectChapterThreshold &&
              (!badge.requiresPerfectChapter || hasPerfectChapter),
        )
        .map((badge) => badge.id),
  );
}
