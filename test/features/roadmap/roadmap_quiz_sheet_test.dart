import 'package:eduethiopia/features/roadmap/game/chapters.dart';
import 'package:eduethiopia/features/roadmap/state/roadmap_controller.dart';
import 'package:eduethiopia/features/roadmap/theme/roadmap_colors.dart';
import 'package:eduethiopia/features/roadmap/widgets/roadmap_quiz_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> makeContainer() async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(
      overrides: [
        roadmapClockProvider.overrideWithValue(() => DateTime(2026, 8, 4, 10)),
      ],
    );
    await container.read(roadmapControllerProvider.future);
    return container;
  }

  Future<void> openQuiz(
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ThemeData(extensions: const [RoadmapColors.light]),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: FilledButton(
                  onPressed: () => showModalBottomSheet<RoadmapActionResult>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) =>
                        RoadmapQuizSheet(chapter: roadmapChapters[0]),
                  ),
                  child: const Text('Open quiz'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open quiz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start chapter'));
    await tester.pumpAndSettle();
  }

  testWidgets('correct answer completes the one-question reward flow', (
    tester,
  ) async {
    final container = await makeContainer();
    addTearDown(container.dispose);
    await openQuiz(tester, container);

    await tester.tap(find.text('Wilhelm Wundt'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Perfect!'), findsOneWidget);

    await tester.tap(find.text('Collect rewards'));
    await tester.pumpAndSettle();
    final state = container.read(roadmapControllerProvider).requireValue;
    expect(state.xp, 50);
    expect(state.gems, 5);
    expect(state.currentChapter, 1);
    expect(state.starsByChapter['integrated_intro'], 3);
  });

  testWidgets('one wrong attempt earns two stars after the correct retry', (
    tester,
  ) async {
    final container = await makeContainer();
    addTearDown(container.dispose);
    await openQuiz(tester, container);

    await tester.tap(find.text('Sigmund Freud'));
    await tester.pumpAndSettle();
    expect(find.text('Try another answer'), findsOneWidget);
    await tester.tap(find.text('Wilhelm Wundt'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Great job!'), findsOneWidget);
    expect(find.text('+40 XP'), findsOneWidget);
    await tester.tap(find.text('Collect rewards'));
    await tester.pumpAndSettle();
    final state = container.read(roadmapControllerProvider).requireValue;
    expect(state.xp, 40);
    expect(state.starsByChapter['integrated_intro'], 2);
  });

  testWidgets('second wrong attempt reveals the answer and completes', (
    tester,
  ) async {
    final container = await makeContainer();
    addTearDown(container.dispose);
    await openQuiz(tester, container);

    await tester.tap(find.text('Sigmund Freud'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('B.F. Skinner'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Correct answer: Wilhelm Wundt'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('Chapter complete'), findsOneWidget);
    expect(find.text('+30 XP'), findsOneWidget);
    await tester.tap(find.text('Collect rewards'));
    await tester.pumpAndSettle();
    final state = container.read(roadmapControllerProvider).requireValue;
    expect(state.xp, 30);
    expect(state.starsByChapter['integrated_intro'], 1);
  });
}
