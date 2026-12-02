import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:soundify/core/theme.dart';
import 'package:soundify/features/auth/session_controller.dart';

/// First screen: logo, a short pause, then the session is checked
/// (first run? logged in? verified?) and the right screen is chosen.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Session bootstrap runs immediately; the gate keeps the splash
    // visible until it completes (and the onboarding has been seen).
    context.read<SessionController>().bootstrap();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1E1C1A), Color(0xFF121212)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: const Icon(Icons.music_note_rounded,
                    color: Colors.white, size: 56),
              ),
              const SizedBox(height: 28),
              const Text('ساندیفای',
                  style: TextStyle(
                      color: AppColors.darkText,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Vazirmatn')),
              const SizedBox(height: 10),
              const Text('موزیک خود را بی‌وقفه گوش کنید',
                  style: TextStyle(color: AppColors.darkMuted, fontSize: 15)),
              const SizedBox(height: 48),
              const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(strokeWidth: 2.4)),
            ],
          ),
        ),
      ),
    );
  }
}

