import 'package:eduethiopia/features/roadmap/game/chapters.dart';
import 'package:eduethiopia/features/roadmap/game/game_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('levels and ranks', () {
    test('starts at level one and levels up at exactly 100 XP', () {
      expect(levelForXp(0), 1);
      expect(xpInLevel(99), 99);
      expect(levelForXp(100), 2);
      expect(xpInLevel(100), 0);
    });

    test('maps level ranges to the correct rank', () {
      expect(rankForLevel(1), 'Freshman');
      expect(rankForLevel(2), 'Sophomore');
      expect(rankForLevel(3), 'Junior');
      expect(rankForLevel(4), 'Senior');
      expect(rankForLevel(5), 'Scholar');
      expect(rankForLevel(20), 'Scholar');
    });
  });

  test('chapter progress is done, now, then locked', () {
    expect(
      chapterProgressState(chapterIndex: 0, currentChapter: 1),
      ChapterProgressState.done,
    );
    expect(
      chapterProgressState(chapterIndex: 1, currentChapter: 1),
      ChapterProgressState.now,
    );
    expect(
      chapterProgressState(chapterIndex: 2, currentChapter: 1),
      ChapterProgressState.locked,
    );
  });

  test('quiz wrong answers map to stars and XP rewards', () {
    expect(quizScoreForWrongAnswers(0).stars, 3);
    expect(quizScoreForWrongAnswers(0).xpReward, 50);
    expect(quizScoreForWrongAnswers(1).stars, 2);
    expect(quizScoreForWrongAnswers(1).xpReward, 40);
    expect(quizScoreForWrongAnswers(2).stars, 1);
    expect(quizScoreForWrongAnswers(2).xpReward, 30);
  });

  test('chapter data includes the six configured questions and answers', () {
    expect(roadmapChapters, hasLength(6));
    expect(roadmapChapters.first.question.options.first, 'Wilhelm Wundt');
    expect(roadmapChapters.first.question.correctOptionIndex, 0);
    expect(roadmapChapters[1].question.correctOptionIndex, 1);
    expect(roadmapChapters[2].question.options[2], 'Experiment');
    expect(roadmapChapters[2].question.correctOptionIndex, 2);
    expect(
      roadmapChapters.map((chapter) => chapter.question.correctOptionIndex),
      [0, 1, 2, 0, 1, 2],
    );
  });

  group('daily streak', () {
    test('claims once on a local date and increments consecutive streak', () {
      final now = DateTime(2026, 4, 12, 9);
      final result = claimDailyStreak(
        currentStreak: 4,
        lastClaimDate: '2026-04-11',
        now: now,
      );

      expect(result.claimed, isTrue);
      expect(result.streak, 5);
      expect(result.lastClaimDate, '2026-04-12');
      expect(result.xpReward, 20);
      expect(result.gemReward, 5);

      final repeated = claimDailyStreak(
        currentStreak: result.streak,
        lastClaimDate: result.lastClaimDate,
        now: now,
      );
      expect(repeated.claimed, isFalse);
      expect(repeated.xpReward, 0);
    });

    test('missed calendar day resets the streak to one', () {
      final result = claimDailyStreak(
        currentStreak: 8,
        lastClaimDate: '2026-04-10',
        now: DateTime(2026, 4, 12, 9),
      );
      expect(result.streak, 1);
    });
  });

  group('daily quests', () {
    test('defines the three target and gem rewards', () {
      expect(dailyQuests.map((quest) => quest.target), [1, 50, 2]);
      expect(dailyQuests.map((quest) => quest.gemReward), [5, 10, 15]);
      expect(dailyQuests.map((quest) => quest.metric), [
        DailyQuestMetric.chapters,
        DailyQuestMetric.xp,
        DailyQuestMetric.chapters,
      ]);
    });

    test('progress uses only the provided today counters', () {
      expect(
        dailyQuestProgress(
          questId: 'earn_50_xp',
          todayXp: 45,
          todayChaptersDone: 1,
        ),
        45,
      );
    });

    test('a ready quest cannot be claimed twice', () {
      final firstClaim = claimDailyQuest(
        questId: 'finish_one_chapter',
        todayXp: 50,
        todayChaptersDone: 1,
        claimedQuestIds: const {},
      );
      expect(firstClaim.claimed, isTrue);
      expect(firstClaim.gemReward, 5);

      final secondClaim = claimDailyQuest(
        questId: 'finish_one_chapter',
        todayXp: 50,
        todayChaptersDone: 1,
        claimedQuestIds: firstClaim.claimedQuestIds,
      );
      expect(secondClaim.claimed, isFalse);
      expect(secondClaim.gemReward, 0);
    });

    test('quest stays unclaimed until it reaches its target', () {
      final result = claimDailyQuest(
        questId: 'finish_two_chapters',
        todayXp: 100,
        todayChaptersDone: 1,
        claimedQuestIds: const {},
      );
      expect(result.claimed, isFalse);
      expect(result.gemReward, 0);
    });
  });

  test('badges unlock at their specified thresholds', () {
    final unlocked = unlockedRoadmapBadges(
      chaptersDone: 1,
      streak: 2,
      xp: 100,
      gems: 20,
      starsByChapter: const {'chapter_0': 3},
    );
    expect(
      unlocked,
      containsAll(['first_step', 'on_fire', 'level_2', 'perfect', 'gem_pro']),
    );
  });
}
