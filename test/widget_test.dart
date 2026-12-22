import 'package:convo/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Onboarding -> Log In -> Sign Up flow and validation work', (
    tester,
  ) async {
    await tester.pumpWidget(const ConvoApp());

    // Skip directly to Log In
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back!'), findsOneWidget);

    // Navigate to Sign Up
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
    expect(
      find.text('Join Convo and start chatting instantly'),
      findsOneWidget,
    );
    expect(find.text('8+ Characters'), findsOneWidget);
    expect(find.text('1 number'), findsOneWidget);
    expect(find.text('1 Uppercase'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('Facebook'), findsOneWidget);

    // Verify mismatch validation
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'user@example.com');
    await tester.enterText(fields.at(1), 'StrongPass1');
    await tester.enterText(fields.at(2), 'Different1');
    await tester.tap(find.text('Create Account'));
    await tester.pump();
    expect(find.text('Passwords do not match'), findsOneWidget);

    // Return to Log In
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back!'), findsOneWidget);
  });
}
