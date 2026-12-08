import 'package:eduethiopia/features/roadmap/screens/roadmap_screen.dart';
import 'package:eduethiopia/features/roadmap/state/roadmap_controller.dart';
import 'package:eduethiopia/features/roadmap/theme/roadmap_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('daily streak can be claimed once and meets the tap target', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final now = DateTime(2026, 9, 7, 9);
    final container = ProviderContainer(
      overrides: [roadmapClockProvider.overrideWithValue(() => now)],
    );
    addTearDown(container.dispose);
    await container.read(roadmapControllerProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ThemeData(extensions: const [RoadmapColors.light]),
          home: const MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: RoadmapScreen(),
          ),
        ),
      ),
    );
    await tester.pump();

    final claimButton = find.text('Claim +20 XP and 5 gems');
    expect(claimButton, findsOneWidget);
    expect(
      tester
          .getSize(
            find.ancestor(
              of: claimButton,
              matching: find.byType(AnimatedContainer),
            ),
          )
          .height,
      greaterThanOrEqualTo(48),
    );
    expect(
      find.bySemanticsLabel('Claim 20 XP and 5 gems daily reward'),
      findsOneWidget,
    );

    await tester.tap(claimButton);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();

    var state = container.read(roadmapControllerProvider).requireValue;
    expect(state.xp, 20);
    expect(state.gems, 5);
    expect(state.streak, 1);

    expect(find.text('Claimed – come back tomorrow'), findsOneWidget);
    await tester.tap(
      find.text('Claimed – come back tomorrow'),
      warnIfMissed: false,
    );
    await tester.pump();
    state = container.read(roadmapControllerProvider).requireValue;
    expect(state.xp, 20);
    expect(state.gems, 5);
  });
}
