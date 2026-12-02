import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:soundify/core/theme.dart';
import 'package:soundify/features/auth/session_controller.dart';
import 'package:soundify/features/auth/screens/splash_screen.dart';
import 'package:soundify/features/auth/screens/onboarding_screen.dart';
import 'package:soundify/features/auth/screens/welcome_screen.dart';
import 'package:soundify/features/music/screens/home_shell.dart';

/// ریشه اپ: فارسی (راست‌چین)، تم تیره به‌صورت پیش‌فرض و مسیریابی مبتنی بر وضعیت نشست.
class SoundifyApp extends StatelessWidget {
  const SoundifyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ساندیفای',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      theme: lightTheme,
      darkTheme: darkTheme,
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [Locale('fa', 'IR'), Locale('en', 'US')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      localeResolutionCallback: (locale, supported) => const Locale('fa', 'IR'),
      home: const SessionGate(),
    );
  }
}

/// انتخاب صفحه بر اساس وضعیت نشست: Splash تا آماده‌سازی اولیه، سپس
/// ورود/خانه؛ و بازگشت خودکار به صفحه ورود وقتی نشست از بین می‌رود.
///
/// Login, sign-up and OTP screens are pushed on top of this gate. Whenever
/// the session flips (logged in, logged out, token refresh failed) those
/// routes are popped so the gate's own screen is visible.
class SessionGate extends StatefulWidget {
  const SessionGate({super.key});

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  AuthStatus? _last;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();

    if (_last != null && _last != session.status) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).popUntil((route) => route.isFirst);
      });
    }
    _last = session.status;

    if (!session.bootstrapped) return const SplashScreen();
    if (!session.onboardingSeen) return const OnboardingScreen();

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: switch (session.status) {
        AuthStatus.authenticated => const HomeShell(key: ValueKey('home')),
        AuthStatus.unknown => const SplashScreen(key: ValueKey('splash')),
        // needsVerification is handled inside the login flow itself,
        // where the email address is known.
        _ => const WelcomeScreen(key: ValueKey('welcome')),
      },
    );
  }
}
