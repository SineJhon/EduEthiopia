import 'package:eduethiopia/features/roadmap/game/chapters.dart';
import 'package:eduethiopia/features/roadmap/state/roadmap_state.dart';
import 'package:eduethiopia/features/roadmap/theme/roadmap_colors.dart';
import 'package:eduethiopia/features/roadmap/widgets/roadmap_chapter_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders accessible done, current, and locked chapter states', (
    tester,
  ) async {
    final state = RoadmapState.initial(now: DateTime(2026, 7, 1)).copyWith(
      currentChapter: 1,
      starsByChapter: const {'integrated_intro': 3},
    );
    RoadmapChapter? selected;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [RoadmapColors.light]),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: SingleChildScrollView(
              child: RoadmapChapterList(
                state: state,
                animate: false,
                onCurrentChapter: (chapter) => selected = chapter,
                onToast: (_) {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(
      find.bySemanticsLabel('Integrated Intro, completed, 3 of 3 stars'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        'Chapter 1, current chapter, up to 50 XP and 5 gems',
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Chapter 2, locked'), findsOneWidget);

    await tester.tap(find.text('Integrated Intro'));
    await tester.pumpAndSettle();
    expect(find.text('Chapter completed'), findsOneWidget);

    await tester.tap(find.text('Chapter 1'));
    await tester.pumpAndSettle();
    expect(selected?.id, roadmapChapters[1].id);

    await tester.tap(find.text('Chapter 2'));
    await tester.pumpAndSettle();
    expect(find.text('Finish the previous chapter first'), findsOneWidget);
  });
}
