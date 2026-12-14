import 'package:eduethiopia/core/services/backend_api.dart';
import 'package:eduethiopia/features/auth/password_recovery_screen.dart';
import 'package:eduethiopia/features/auth/password_requirements_checklist.dart';
import 'package:eduethiopia/features/auth/student_password_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('student password policy', () {
    test('enforces 8–128 characters, a letter, a number, and a special character', () {
      expect(meetsStudentPasswordPolicy('Abcdefg1!'), isTrue);
      expect(meetsStudentPasswordPolicy('${'a' * 126}1!'), isTrue);
      expect(meetsStudentPasswordPolicy('1234567!'), isFalse);
      expect(meetsStudentPasswordPolicy('Abcdefg!'), isFalse);
      expect(meetsStudentPasswordPolicy('Abcdefg1'), isFalse);
      expect(meetsStudentPasswordPolicy('A1!'), isFalse);
      expect(meetsStudentPasswordPolicy('${'a' * 127}1!'), isFalse);
    });
  });

  testWidgets('renders shared checklist below password, disables submit until valid & matching, and completes reset', (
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

    final newPasswordRect = tester.getRect(find.byKey(const Key('new-password')));
    final checklistRect = tester.getRect(
      find.byKey(const Key('password-requirements-checklist')),
    );
    final confirmPasswordRect = tester.getRect(
      find.byKey(const Key('confirm-password')),
    );
    expect(checklistRect.top, greaterThanOrEqualTo(newPasswordRect.bottom));
    expect(confirmPasswordRect.top, greaterThanOrEqualTo(checklistRect.bottom));

    // Weak or mismatched password keeps the update button disabled.
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('update-password'))).onPressed,
      isNull,
    );

    await tester.enterText(find.byKey(const Key('new-password')), 'Example1!');
    await tester.enterText(
      find.byKey(const Key('confirm-password')),
      'Example2!',
    );
    await tester.pump();
    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('update-password'))).onPressed,
      isNull,
    );
    expect(updateCalls, 0);

    await tester.enterText(
      find.byKey(const Key('confirm-password')),
      'Example1!',
    );
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('update-password'))).onPressed,
      isNotNull,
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

  testWidgets('displays specific same_password error in English and Amharic via language toggle', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PasswordRecoveryScreen(
          recoveryAccessToken: 'test recovery access token',
          isAmharic: false,
          completeReset: (_, _) async => throw const BackendException(
            'You cannot reuse your current password.',
            400,
            code: 'same_password',
          ),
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
    await tester.pump();
    await tester.tap(find.byKey(const Key('update-password')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('password-reset-error')), findsOneWidget);
    expect(
      find.text(
        'You cannot reuse your current password. Please choose a different password.',
      ),
      findsOneWidget,
    );
    expect(find.text('Your password has been updated.'), findsNothing);

    await tester.tap(find.text('አማርኛ'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'የአሁኑን የይለፍ ቃል እንደገና መጠቀም አይችሉም። እባክዎ የተለየ የይለፍ ቃል ይምረጡ።',
      ),
      findsOneWidget,
    );
    expect(find.byType(PasswordRequirementsChecklist), findsOneWidget);
  });
}
