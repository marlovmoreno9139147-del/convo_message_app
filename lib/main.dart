import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/services/presence_service.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'features/auth/screens/auth_gate.dart';
import 'features/notifications/services/push_notification_service.dart';

import 'core/theme/convo_palette.dart';
import 'core/theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  PushNotificationService.registerBackgroundHandler();
  await _activateAppCheck();
  await ThemeController.instance.load();
  PresenceService.instance.start();
  await PushNotificationService.instance.initialize();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const ConvoApp());
}

Future<void> _activateAppCheck() async {
  // Web requires a reCAPTCHA site key configured in Firebase Console.
  if (kIsWeb) return;

  try {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleDeviceCheckProvider(),
    );
  } catch (e) {
    debugPrint('Firebase App Check activation skipped: $e');
  }
}

class ConvoApp extends StatelessWidget {
  const ConvoApp({super.key, this.home});

  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) {
        return MaterialApp(
          navigatorKey: PushNotificationService.instance.navigatorKey,
          title: 'Convo',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeController.instance.mode,
          themeAnimationDuration: const Duration(milliseconds: 220),
          builder: (context, child) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final navBg = isDark
                ? ConvoPalette.dark.background
                : ConvoPalette.light.background;

            return AnnotatedRegion<SystemUiOverlayStyle>(
              value:
                  (isDark
                          ? SystemUiOverlayStyle.light
                          : SystemUiOverlayStyle.dark)
                      .copyWith(
                        statusBarColor: Colors.transparent,
                        systemNavigationBarColor: navBg,
                        systemNavigationBarIconBrightness: isDark
                            ? Brightness.light
                            : Brightness.dark,
                      ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: home ?? const AuthGate(),
        );
      },
    );
  }
}
