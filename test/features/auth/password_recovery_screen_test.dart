import 'package:eduethiopia/features/auth/password_recovery_screen.dart';
import 'package:eduethiopia/features/auth/student_password_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('student password policy', () {
    test('enforces 8–128 characters, a number, and a special character', () {
      expect(meetsStudentPasswordPolicy('Abcdefg1!'), isTrue);
      expect(meetsStudentPasswordPolicy('${'a' * 126}1!'), isTrue);
      expect(meetsStudentPasswordPolicy('Abcdefg!'), isFalse);
      expect(meetsStudentPasswordPolicy('Abcdefg1'), isFalse);
      expect(meetsStudentPasswordPolicy('A1!'), isFalse);
      expect(meetsStudentPasswordPolicy('${'a' * 127}1!'), isFalse);
    });
  });

  testWidgets('rejects mismatch then completes update and returns to sign in', (
    tester,
  ) async {
    var updateCalls = 0;
    var cleanupCalls = 0;
    var continueCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PasswordRecoveryScreen(
          recoveryAccessToken: 'test recovery access token',
          isAmharic: false,
          completeReset: (token, password) async {
            updateCalls++;
            expect(token, 'test recovery access token');
            expect(password, 'Example1!');
          },
          onPasswordUpdated: () async {
            cleanupCalls++;
          },
          onContinue: () => continueCalls++,
        ),
      ),
    );

    await tester.enterText(find.byKey(const Key('new-password')), 'Example1!');
    await tester.enterText(
      find.byKey(const Key('confirm-password')),
      'Example2!',
    );
    await tester.tap(find.byKey(const Key('update-password')));
    await tester.pump();
    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(updateCalls, 0);

    await tester.enterText(
      find.byKey(const Key('confirm-password')),
      'Example1!',
    );
    await tester.tap(find.byKey(const Key('toggle-new-password')));
    expect(
      tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const Key('new-password')),
              matching: find.byType(TextField),
            ),
          )
          .obscureText,
      isFalse,
    );
    await tester.tap(find.byKey(const Key('update-password')));
    await tester.pumpAndSettle();

    expect(updateCalls, 1);
    expect(cleanupCalls, 1);
    expect(find.text('Your password has been updated.'), findsOneWidget);
    await tester.tap(find.text('Return to sign in'));
    expect(continueCalls, 1);
  });

  testWidgets('shows safe failure and leaves completion unavailable', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PasswordRecoveryScreen(
          recoveryAccessToken: 'test recovery access token',
          isAmharic: false,
          completeReset: (_, _) async => throw Exception('server internals'),
          onPasswordUpdated: () async {},
          onContinue: () {},
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('new-password')), 'Example1!');
    await tester.enterText(
      find.byKey(const Key('confirm-password')),
      'Example1!',
    );
    await tester.tap(find.byKey(const Key('update-password')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('password-reset-error')), findsOneWidget);
    expect(find.text('Your password has been updated.'), findsNothing);
  });
}
