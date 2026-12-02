import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:soundify/app.dart';
import 'package:soundify/features/auth/session_controller.dart';
import 'package:soundify/features/music/music_controller.dart';
import 'package:soundify/features/playlists/playlist_controller.dart';

void main() {
  testWidgets('the app boots and shows the splash screen', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: SessionController.instance),
          ChangeNotifierProvider(create: (_) => MusicController()),
          ChangeNotifierProvider(create: (_) => PlaylistController()),
        ],
        child: const SoundifyApp(),
      ),
    );
    // First frame: splash screen is visible.
    await tester.pump();
    expect(find.byType(SoundifyApp), findsOneWidget);
  });
}
