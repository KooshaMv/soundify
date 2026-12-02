import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:soundify/core/theme.dart';
import 'package:soundify/features/music/data/models.dart';
import 'package:soundify/features/music/music_controller.dart';

/// کارت یک ترک: کاور، عنوان، خواننده، مدت زمان، دکمه لایک و افزودن به پلی‌لیست.
class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    this.onTap,
    this.onAddToPlaylist,
  });

  final Track track;
  final VoidCallback? onTap;
  final VoidCallback? onAddToPlaylist;

  @override
  Widget build(BuildContext context) {
    final music = context.watch<MusicController>();
    final fav = music.isFavorite(track.id);
    final isCurrent = music.current?.id == track.id && music.hasQueue;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: CachedNetworkImage(
          imageUrl: track.coverUrl,
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          placeholder: (_, _) => Container(
            width: 56,
            height: 56,
            color: AppColors.darkSurfaceHigh,
            child: const Icon(Icons.music_note_rounded,
                color: AppColors.darkMuted),
          ),
          errorWidget: (_, _, _) => Container(
            width: 56,
            height: 56,
            color: AppColors.darkSurfaceHigh,
            child: const Icon(Icons.music_note_rounded,
                color: AppColors.darkMuted),
          ),
        ),
      ),
      title: Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: isCurrent ? AppColors.accent : AppColors.darkText,
          fontSize: 15,
          fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      subtitle: Text(
        '${track.artist}${track.album.isEmpty ? '' : ' • ${track.album}'}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: AppColors.darkMuted, fontSize: 13),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _formatDuration(track.duration),
            style: const TextStyle(color: AppColors.darkMuted, fontSize: 13),
          ),
          const SizedBox(width: 10),
          if (onAddToPlaylist != null)
            IconButton(
              icon: const Icon(Icons.playlist_add_rounded,
                  color: AppColors.darkMuted),
              onPressed: onAddToPlaylist,
            ),
          IconButton(
            icon: Icon(
              fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: fav ? AppColors.accent : AppColors.darkMuted,
            ),
            onPressed: () => music.toggleFavorite(
                track,
                () async => fav
                    ? music.repository.removeFavorite(track.id)
                    : music.repository.addFavorite(track.id),
              ),
          ),
        ],
      ),
    );
  }
}

String _formatDuration(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}
