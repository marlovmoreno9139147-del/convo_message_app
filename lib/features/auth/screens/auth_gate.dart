import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/convo_palette.dart';
import '../../home/screens/home_screen.dart';
import '../../onboarding/screens/onboarding_screen.dart';
import '../services/auth_service.dart';
import 'verify_email_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final authService = AuthService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: palette.background,
            body: Center(
              child: CircularProgressIndicator(color: palette.primary),
            ),
          );
        }

        final user = snapshot.data;
        if (user != null) {
          if (authService.requiresEmailVerification(user)) {
            return const VerifyEmailScreen();
          }
          return const HomeScreen();
        }

        return const OnboardingScreen();
      },
    );
  }
}
