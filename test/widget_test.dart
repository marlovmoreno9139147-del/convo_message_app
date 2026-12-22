import 'package:convo/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Onboarding advances to Slide 2 and navigates to Log In', (
    tester,
  ) async {
    await tester.pumpWidget(const ConvoApp());

    // Slide 1 -> Slide 2
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Get started'), findsOneWidget);

    // Slide 2 -> Log In
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Login to continue your conversations'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('Facebook'), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);
  });
}
