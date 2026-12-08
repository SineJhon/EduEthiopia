import 'dart:convert';

import 'package:eduethiopia/features/roadmap/state/roadmap_controller.dart';
import 'package:eduethiopia/features/roadmap/state/roadmap_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('date rollover clears only today counters and quest claims', () async {
    final yesterday = DateTime(2026, 4, 11, 9);
    final today = DateTime(2026, 4, 12, 9);
    final saved = RoadmapState.initial(now: yesterday)
        .copyWith(
          xp: 75,
          gems: 12,
          currentChapter: 1,
          todayXp: 50,
          todayChaptersDone: 1,
          claimedQuestIds: const {'finish_one_chapter'},
          unlockedBadgeIds: const {'first_step'},
          themePreference: RoadmapThemePreference.dark,
        )
        .toJson();
    SharedPreferences.setMockInitialValues({
      roadmapStateStorageKey: jsonEncode(saved),
    });

    final container = ProviderContainer(
      overrides: [roadmapClockProvider.overrideWithValue(() => today)],
    );
    addTearDown(container.dispose);

    final state = await container.read(roadmapControllerProvider.future);

    expect(state.todayDate, '2026-04-12');
    expect(state.todayXp, 0);
    expect(state.todayChaptersDone, 0);
    expect(state.claimedQuestIds, isEmpty);
    expect(state.xp, 75);
    expect(state.gems, 12);
    expect(state.currentChapter, 1);
    expect(state.unlockedBadgeIds, {'first_step'});
    expect(state.themePreference, RoadmapThemePreference.dark);

    final preferences = await SharedPreferences.getInstance();
    final persisted = jsonDecode(
      preferences.getString(roadmapStateStorageKey)!,
    ) as Map<String, dynamic>;
    expect(persisted['todayDate'], '2026-04-12');
    expect(persisted['todayXp'], 0);
  });

  test('chapter completion persists progress, rewards, and theme', () async {
    final now = DateTime(2026, 5, 8, 10);
    SharedPreferences.setMockInitialValues({});
    final firstContainer = ProviderContainer(
      overrides: [roadmapClockProvider.overrideWithValue(() => now)],
    );

    await firstContainer.read(roadmapControllerProvider.future);
    final result = await firstContainer
        .read(roadmapControllerProvider.notifier)
        .completeChapter(chapterId: 'integrated_intro', stars: 3);
    expect(result.success, isTrue);
    expect(result.xpGained, 50);
    expect(result.gemsGained, 5);
    expect(
      result.newlyUnlockedBadgeIds,
      containsAll(['first_step', 'perfect']),
    );

    await firstContainer
        .read(roadmapControllerProvider.notifier)
        .setThemePreference(RoadmapThemePreference.dark);
    firstContainer.dispose();

    final secondContainer = ProviderContainer(
      overrides: [roadmapClockProvider.overrideWithValue(() => now)],
    );
    addTearDown(secondContainer.dispose);
    final restored = await secondContainer.read(
      roadmapControllerProvider.future,
    );

    expect(restored.xp, 50);
    expect(restored.gems, 5);
    expect(restored.currentChapter, 1);
    expect(restored.starsByChapter['integrated_intro'], 3);
    expect(restored.todayXp, 50);
    expect(restored.todayChaptersDone, 1);
    expect(restored.unlockedBadgeIds, containsAll(['first_step', 'perfect']));
    expect(restored.themePreference, RoadmapThemePreference.dark);
  });

  test(
    'chapter completion rejects locked, repeated, or invalid rewards',
    () async {
      final now = DateTime(2026, 5, 8, 10);
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer(
        overrides: [roadmapClockProvider.overrideWithValue(() => now)],
      );
      addTearDown(container.dispose);
      await container.read(roadmapControllerProvider.future);
      final controller = container.read(roadmapControllerProvider.notifier);

      expect(
        (await controller.completeChapter(
          chapterId: 'chapter_1',
          stars: 3,
        )).success,
        isFalse,
      );
      expect(
        (await controller.completeChapter(
          chapterId: 'integrated_intro',
          stars: 0,
        )).success,
        isFalse,
      );
    },
  );

  test('streak and quest actions grant rewards at most once', () async {
    final now = DateTime(2026, 6, 2, 8);
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(
      overrides: [roadmapClockProvider.overrideWithValue(() => now)],
    );
    addTearDown(container.dispose);
    await container.read(roadmapControllerProvider.future);
    final controller = container.read(roadmapControllerProvider.notifier);

    final streakClaim = await controller.claimStreak();
    expect(streakClaim.success, isTrue);
    expect(streakClaim.xpGained, 20);
    expect(streakClaim.gemsGained, 5);
    expect((await controller.claimStreak()).success, isFalse);

    final chapterResult = await controller.completeChapter(
      chapterId: 'integrated_intro',
      stars: 2,
    );
    expect(chapterResult.success, isTrue);

    final questClaim = await controller.claimQuest(
      questId: 'finish_one_chapter',
    );
    expect(questClaim.success, isTrue);
    expect(questClaim.gemsGained, 5);
    expect(
      (await controller.claimQuest(questId: 'finish_one_chapter')).success,
      isFalse,
    );

    final state = container.read(roadmapControllerProvider).requireValue;
    expect(state.xp, 60);
    expect(state.gems, 15);
    expect(state.streak, 1);
    expect(state.todayXp, 60);
    expect(state.todayChaptersDone, 1);
    expect(state.claimedQuestIds, contains('finish_one_chapter'));
  });
}
