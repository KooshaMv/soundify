import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:soundify/core/theme.dart';
import 'package:soundify/features/music/data/models.dart';
import 'package:soundify/features/playlists/playlist_controller.dart';

/// Shows the user's playlists and adds [track] to the picked one. The
/// first row creates a new playlist on the spot, so the sheet also works
/// before the user has any playlist.
Future<void> showAddToPlaylistSheet(BuildContext context, Track track) async {
  final playlists = context.read<PlaylistController>();
  final messenger = ScaffoldMessenger.of(context);
  if (playlists.list.isEmpty) await playlists.load();
  if (!context.mounted) return;

  // null = closed, -1 = "new playlist", otherwise a playlist id.
  final id = await showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheet).size.height * 0.6),
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text('افزودن «${track.title}» به…',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16)),
              ),
              ListTile(
                leading: const Icon(Icons.add_circle_outline_rounded,
                    color: AppColors.accent),
                title: const Text('پلی‌لیست جدید'),
                onTap: () => Navigator.pop(sheet, -1),
              ),
              for (final p in playlists.list)
                ListTile(
                  leading: const Icon(Icons.queue_music_rounded,
                      color: AppColors.accent),
                  title: Text(p.name),
                  subtitle: Text('${p.trackCount} آهنگ',
                      style: const TextStyle(
                          color: AppColors.darkMuted, fontSize: 12.5)),
                  onTap: () => Navigator.pop(sheet, p.id),
                ),
            ],
          ),
        ),
      ),
    ),
  );
  if (id == null || !context.mounted) return;

  var target = id;
  if (id == -1) {
    final name = await askPlaylistName(context);
    if (name == null || !context.mounted) return;
    final created = await playlists.create(name, '');
    if (created == null) {
      messenger.showSnackBar(SnackBar(
          content: Text(playlists.actionError ?? 'ساخت پلی‌لیست انجام نشد.')));
      return;
    }
    target = created.id;
  }
  final ok = await playlists.addTrack(target, track.id);
  messenger.showSnackBar(SnackBar(
      content: Text(ok
          ? '«${track.title}» به پلی‌لیست اضافه شد.'
          : (playlists.actionError ?? 'افزودن انجام نشد.'))));
}

/// A small dialog asking for a playlist name. Returns null on cancel.
Future<String?> askPlaylistName(BuildContext context) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (dialog) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: const Text('پلی‌لیست جدید'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'نام پلی‌لیست'),
          onSubmitted: (v) {
            if (v.trim().isNotEmpty) Navigator.pop(dialog, v.trim());
          },
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('انصراف')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
            onPressed: () {
              final v = controller.text.trim();
              if (v.isNotEmpty) Navigator.pop(dialog, v);
            },
            child: const Text('ساختن'),
          ),
        ],
      ),
    ),
  );
}
