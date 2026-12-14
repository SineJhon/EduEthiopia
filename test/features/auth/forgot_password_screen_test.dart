import 'dart:async';

import 'package:eduethiopia/features/auth/forgot_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'validates email and sends a generic confirmation with cooldown',
    (tester) async {
      final requestedEmails = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: ForgotPasswordScreen(
            initialEmail: '  student@example.edu  ',
            requestReset: (email) async {
              requestedEmails.add(email);
              return 'response does not control the displayed copy';
            },
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('send-recovery-email')));
      await tester.pump();
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(requestedEmails, isEmpty);

      await tester.enterText(
        find.byKey(const Key('recovery-email')),
        'student@example.edu',
      );
      await tester.tap(find.byKey(const Key('send-recovery-email')));
      await tester.pump();
      await tester.pump();

      expect(requestedEmails, ['student@example.edu']);
      expect(find.text('Check your email'), findsOneWidget);
      expect(
        find.textContaining('If an account matches this address'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('recovery-cooldown')), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('send-recovery-email')))
            .onPressed,
        isNull,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('prevents duplicate requests while a request is pending', (
    tester,
  ) async {
    final completer = Completer<String>();
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ForgotPasswordScreen(
          initialEmail: 'student@example.edu',
          requestReset: (_) {
            calls++;
            return completer.future;
          },
        ),
      ),
    );
    final button = find.byKey(const Key('send-recovery-email'));
    await tester.tap(button);
    await tester.pump();
    await tester.tap(button);
    expect(calls, 1);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    completer.complete('ok');
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('supports Amharic toggle on forgot password screen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ForgotPasswordScreen(
          initialEmail: '',
          requestReset: (_) async => 'ok',
        ),
      ),
    );
    expect(find.text('Forgot password'), findsOneWidget);
    await tester.tap(find.text('አማርኛ'));
    await tester.pumpAndSettle();

    expect(find.text('የይለፍ ቃል ማስመለስ'), findsOneWidget);
    expect(find.text('የማስመለሻ ኢሜይል ላክ'), findsOneWidget);
  });
}
