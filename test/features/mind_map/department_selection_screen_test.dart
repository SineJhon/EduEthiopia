import 'package:eduethiopia/features/mind_map/department_selection_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('department selection previews the plan and enables start', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: DepartmentSelectionScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('7 subjects'), findsOneWidget);
    expect(find.text('8 subjects'), findsNWidgets(2));
    expect(find.textContaining('weeks'), findsNothing);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    await tester.tap(find.text('Freshman'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(FilledButton),
        matching: find.text('Start Freshman roadmap'),
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );

    await tester.ensureVisible(find.text('Others'));
    await tester.tap(find.text('Others'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(FilledButton),
        matching: find.text('Start Others roadmap'),
      ),
      findsOneWidget,
    );
  });
}
