import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:soundify/core/theme.dart';
import 'package:soundify/features/auth/session_controller.dart';
import 'package:soundify/features/music/music_controller.dart';
import 'package:soundify/features/auth/screens/login_screen.dart';
import 'package:soundify/features/music/player/widgets/mini_player.dart';
import 'package:soundify/features/music/screens/home_screen.dart';
import 'package:soundify/features/music/screens/library_screen.dart';
import 'package:soundify/features/search/search_screen.dart';
import 'package:soundify/features/settings/profile_screen.dart';

/// The authenticated shell: bottom navigation (خانه / جست‌وجو / کتابخانه /
/// پروفایل) plus a persistent floating mini-player above it.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // Hearts across the app reflect the server's favorites from the start.
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => context.read<MusicController>().refreshFavorites());
  }

  static const _screens = [HomeScreen(), SearchScreen(), LibraryScreen(), ProfileScreen()];

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final playbackError = context.select<MusicController, String?>(
        (m) => m.playbackError);
    if (playbackError != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(playbackError)));
        context.read<MusicController>().playbackError = null;
      });
    }
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: IndexedStack(index: _tab, children: _screens),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The mini player sits right above the navigation bar and is
            // shown on every tab while a track is loaded.
            const MiniPlayer(),
            NavigationBar(
              indicatorColor: AppColors.accent.withValues(alpha: 0.22),
              selectedIndex: _tab,
              onDestinationSelected: (i) {
                if (i == 3 && !session.isLoggedIn) {
                  // Profile requires an account.
                  Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const LoginScreen()));
                  return;
                }
                setState(() => _tab = i);
              },
              destinations: const [
                NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: 'خانه'),
                NavigationDestination(
                    icon: Icon(Icons.search_rounded),
                    selectedIcon: Icon(Icons.search),
                    label: 'جست‌وجو'),
                NavigationDestination(
                    icon: Icon(Icons.library_music_outlined),
                    selectedIcon: Icon(Icons.library_music_rounded),
                    label: 'کتابخانه'),
                NavigationDestination(
                    icon: Icon(Icons.person_outline_rounded),
                    selectedIcon: Icon(Icons.person_rounded),
                    label: 'پروفایل'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
