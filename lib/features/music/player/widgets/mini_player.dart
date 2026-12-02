import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:soundify/core/theme.dart';
import 'package:soundify/features/music/music_controller.dart';
import 'package:soundify/features/music/player/screens/full_player_screen.dart';

/// مینی‌پلیر شناور: پایین همه‌ی صفحات، تا وقتی ترکی در پخش است.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final music = context.watch<MusicController>();
    final t = music.current;
    if (t == null) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const FullPlayerScreen()),
      ),
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: AppColors.darkSurfaceHigh,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF3A3733)),
        ),
        child: Row(
          children: [
            _cover(t.coverUrl),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(t.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.darkText,
                          fontSize: 14,
                          fontWeight: FontWeight.w600)),
                  Text(t.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.darkMuted, fontSize: 12)),
                ],
              ),
            ),
            IconButton(
              icon: Icon(music.isPlaying
                  ? Icons.pause_circle_filled
                  : Icons.play_circle_fill),
              color: AppColors.accent,
              iconSize: 38,
              onPressed: music.toggle,
            ),
            IconButton(
              icon: const Icon(Icons.skip_next_rounded),
              color: AppColors.accent,
              iconSize: 30,
              onPressed: music.next,
            ),
          ],
        ),
      ),
    );
  }

  Widget _cover(String url) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: CachedNetworkImage(
        imageUrl: url,
        width: 46,
        height: 46,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => Container(
          color: AppColors.darkSurface,
          child: const Icon(Icons.music_note_rounded,
              color: AppColors.darkMuted, size: 22),
        ),
      ),
    );
  }
}
