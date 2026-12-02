import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:soundify/core/theme.dart';
import 'package:soundify/core/widgets/states.dart';
import 'package:soundify/features/auth/session_controller.dart';
import 'package:soundify/features/music/music_controller.dart';
import 'package:soundify/features/playlists/playlist_controller.dart';

/// پروفایل کاربر + تنظیمات امنیتی (ورود بیومتریک + وضعیت دستگاه).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _bioBusy = false;

  Future<void> _toggleBiometric(bool value) async {
    final session = context.read<SessionController>();
    if (!session.canUseBiometric) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('این دستگاه از اثر انگشت / چهره پشتیبانی نمی‌کند.')));
      return;
    }
    setState(() => _bioBusy = true);
    final error = await session.setBiometricEnabled(value);
    if (!mounted) return;
    setState(() => _bioBusy = false);
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _logout() async {
    final session = context.read<SessionController>();
    final music = context.read<MusicController>();
    final playlists = context.read<PlaylistController>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('خروج از حساب'),
          content: const Text('از حساب کاربری خود خارج می‌شوید؟'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: const Text('انصراف')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('خروج'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await session.logout();
      await music.reset();
      playlists.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final user = session.user;

    if (user == null) {
      return const Scaffold(body: LoadingBox());
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('پروفایل')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
          children: [
            Row(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: AppColors.darkSurfaceHigh,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Icon(Icons.person_rounded,
                      color: AppColors.accent, size: 42),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.nameOrUsername,
                        style: const TextStyle(
                            color: AppColors.darkText,
                            fontSize: 20,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(user.email,
                        style: const TextStyle(
                            color: AppColors.darkMuted, fontSize: 13)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          user.isVerified
                              ? Icons.verified_rounded
                              : Icons.info_outline_rounded,
                          size: 16,
                          color: user.isVerified
                              ? Color(0xFF3DD68C)
                              : AppColors.darkMuted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          user.isVerified
                              ? 'ایمیل تأیید شده است'
                              : 'ایمیل تأیید نشده است',
                          style: const TextStyle(
                              color: AppColors.darkMuted, fontSize: 12.5)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 26),
            const Divider(color: Color(0xFF3A3733)),
            const SizedBox(height: 10),
            const Text('امنیت',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkText)),
            const SizedBox(height: 6),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.fingerprint_rounded,
                  color: AppColors.accent),
              title: const Text('ورود با اثر انگشت / چهره'),
              subtitle: Text(
                  session.biometricEnabled ? 'فعال است' : 'غیرفعال است',
                  style: const TextStyle(
                      color: AppColors.darkMuted, fontSize: 12.5)),
              trailing: Switch(
                value: session.biometricEnabled && session.canUseBiometric,
                onChanged: _bioBusy ? null : (v) => _toggleBiometric(v)
              ),
            ),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.security_rounded,
                  color: AppColors.accent),
              title: const Text('وضعیت امنیتی دستگاه'),
              subtitle: Text(
                session.securityReport,
                style: const TextStyle(
                    color: AppColors.darkMuted, fontSize: 12.5)),
            ),
            const SizedBox(height: 24),
            const Divider(color: Color(0xFF3A3733)),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accent,
                  side: const BorderSide(color: AppColors.accent, width: 1.4),
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              icon: const Icon(Icons.exit_to_app_rounded),
              label: const Text('خروج از حساب'),
              onPressed: _logout,
            ),
          ],
        ),
      ),
    );
  }
}
