import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:soundify/core/config.dart';
import 'package:soundify/core/theme.dart';
import 'package:soundify/features/auth/session_controller.dart';

/// Introduction slider shown only on the very first launch.
/// A flag is stored in [SharedPreferences] so it never shows again.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _pages = [
    (
      Icons.headphones_rounded,
      'گوش کنید، بی‌وقفه',
      'هزاران آهنگ فارسی و بین‌المللی را به‌صورت آنلاین و باکیفیت پخش کنید.',
    ),
    (
      Icons.fingerprint_rounded,
      'امن و سریع',
      'حساب امن با تأیید ایمیل و ورود سریع با اثر انگشت یا چهره.',
    ),
    (
      Icons.music_note_rounded,
      'همیشه در پس‌زمینه',
      'موسیقی هنگام کار با برنامه‌های دیگر یا خاموش‌بودن صفحه ادامه پیدا می‌کند.',
    ),
  ];

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConfig.kOnboardingSeen, true);
    if (mounted) {
      context.read<SessionController>().setOnboardingSeen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _page == _pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _finish,
                child: const Text('رد کردن',
                    style: TextStyle(color: AppColors.darkMuted)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                itemCount: _pages.length,
                itemBuilder: (context, i) {
                  final (icon, title, body) = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 32, vertical: 16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 132,
                          height: 132,
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(36),
                          ),
                          child: Icon(icon,
                              color: AppColors.accent, size: 72),
                        ),
                        const SizedBox(height: 28),
                        Text(title,
                            style: const TextStyle(
                                color: AppColors.darkText,
                                fontSize: 24,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 14),
                        Text(body,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: AppColors.darkMuted,
                                fontSize: 15,
                                height: 1.8)),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pages.length, (i) {
                final active = i == _page;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 26 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? AppColors.accent : AppColors.darkMuted,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 8,32,32),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    padding: const EdgeInsets.symmetric(vertical: 16)),
                onPressed: isLast
                    ? _finish
                    : () => _controller.nextPage(
                        duration: const Duration(milliseconds: 320),
                        curve: Curves.easeOutCubic),
                child: Text(
                    isLast ? 'شروع کنیم' : 'بعدی',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
