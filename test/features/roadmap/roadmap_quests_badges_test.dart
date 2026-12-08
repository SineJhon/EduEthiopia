import 'package:eduethiopia/features/roadmap/theme/roadmap_colors.dart';
import 'package:eduethiopia/features/roadmap/widgets/roadmap_badges_card.dart';
import 'package:eduethiopia/features/roadmap/widgets/roadmap_quest_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('daily quests show progress, readiness, and claim action', (
    tester,
  ) async {
    String? claimedQuest;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [RoadmapColors.light]),
        home: Scaffold(
          body: RoadmapQuestCard(
            todayXp: 50,
            todayChaptersDone: 1,
            claimedQuestIds: const {},
            onClaim: (questId) => claimedQuest = questId,
          ),
        ),
      ),
    );

    expect(find.text('2 ready'), findsOneWidget);
    expect(find.text('Finish 1 chapter'), findsOneWidget);
    expect(find.text('Earn 50 XP today'), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('+5 gem'), findsOneWidget);
    expect(find.text('+10 gem'), findsOneWidget);

    await tester.tap(find.text('+5 gem'));
    expect(claimedQuest, 'finish_one_chapter');

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [RoadmapColors.light]),
        home: Scaffold(
          body: RoadmapQuestCard(
            todayXp: 50,
            todayChaptersDone: 1,
            claimedQuestIds: const {'finish_one_chapter'},
            onClaim: (questId) => claimedQuest = questId,
          ),
        ),
      ),
    );
    expect(find.text('1 ready'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Finish 1 chapter, reward claimed'),
      findsOneWidget,
    );
  });

  testWidgets('badge circles reflect locked and unlocked progress', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [RoadmapColors.light]),
        home: Scaffold(
          body: RoadmapBadgesCard(
            unlockedBadgeIds: const {'first_step', 'perfect'},
          ),
        ),
      ),
    );

    expect(find.text('2/5'), findsOneWidget);
    expect(find.bySemanticsLabel('First step, unlocked'), findsOneWidget);
    expect(find.bySemanticsLabel('On fire, locked'), findsOneWidget);
    expect(find.bySemanticsLabel('Perfect, unlocked'), findsOneWidget);
  });
}
