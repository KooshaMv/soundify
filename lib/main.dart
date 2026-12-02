import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart' show runApp, WidgetsFlutterBinding;
import 'package:material_ui/material_ui.dart' show Colors;
import 'package:flutter/services.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:provider/provider.dart';

import 'package:soundify/app.dart';
import 'package:soundify/features/auth/session_controller.dart';
import 'package:soundify/features/music/music_controller.dart';
import 'package:soundify/features/playlists/playlist_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The media/notification service must be started before anything else.
  // (Not supported on the web; the app is Android-first.)
  if (!kIsWeb) {
    await JustAudioBackground.init(
      androidNotificationChannelName: 'Soundify',
      androidNotificationChannelId: 'ir.soundify.app.soundify.audio',
      androidNotificationOngoing: true,
      androidResumeOnClick: true,
      // Required together with an ongoing notification; the notification
      // stays visible (and dismissible) while paused.
      androidStopForegroundOnPause: true,
      // White silhouette: Android draws notification icons as a mask.
      androidNotificationIcon: 'drawable/ic_stat_music',
    );
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );

  runApp(
    MultiProvider(
      providers: [
        // Bootstrapped by the splash screen.
        ChangeNotifierProvider.value(value: SessionController.instance),
        ChangeNotifierProvider(create: (_) => MusicController()),
        ChangeNotifierProvider(create: (_) => PlaylistController()),
      ],
      child: const SoundifyApp(),
    ),
  );
}
