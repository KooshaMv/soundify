import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:soundify/core/theme.dart';
import 'package:soundify/core/widgets/states.dart';
import 'package:soundify/features/music/data/models.dart';
import 'package:soundify/features/music/music_controller.dart';
import 'package:soundify/features/music/widgets/track_tile.dart';
import 'package:soundify/features/playlists/playlist_controller.dart';
import 'package:soundify/features/playlists/add_to_playlist_sheet.dart';

/// جزئیات یک پلی‌لیست: ویرایش نام/توضیحات، حذف، افزودن و حذف ترک.
class PlaylistDetailScreen extends StatefulWidget {
  const PlaylistDetailScreen({super.key, required this.playlist});

  final Playlist playlist;

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  @override
  void initState() {
    super.initState();
    // The list endpoint returns playlists without tracks: load the detail.
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => context.read<PlaylistController>().open(widget.playlist.id));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<PlaylistController>();
    final music = context.watch<MusicController>();
    final p = c.currentDetail?.id == widget.playlist.id
        ? c.currentDetail!
        : widget.playlist;
    final tracks = p.tracks.map((pt) => pt.track).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(p.name),
          actions: [
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'edit') {
                  final ok = await _editDialog(context, p);
                  if (ok == true) await c.open(p.id);
                } else if (v == 'delete') {
                  final ok = await _confirmDelete(context, p);
                  if (ok == true && context.mounted) {
                    final nav = Navigator.of(context);
                    await c.delete(p.id);
                    nav.pop();
                  }
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('ویرایش پلی‌لیست')),
                PopupMenuItem(value: 'delete', child: Text('حذف پلی‌لیست')),
              ],
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () => c.open(p.id),
          child: c.detailLoading
              ? const LoadingBox()
              : c.detailError != null
                  ? ErrorBox(
                      message: c.detailError!, onRetry: () => c.open(p.id))
                  : tracks.isEmpty
                      ? const EmptyBox(
                          text: 'این پلی‌لیست خالی است.',
                          icon: Icons.queue_music_rounded)
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(8, 8,8,110),
                          itemCount: tracks.length,
                          itemBuilder: (context, i) {
                            final t = tracks[i];
                            return Dismissible(
                              key: ValueKey('pl-$i-${t.id}'),
                              direction: DismissDirection.startToEnd,
                              background: Container(
                                alignment: AlignmentDirectional.centerEnd,
                                color: AppColors.accent,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 24),
                                child: const Icon(Icons.delete_rounded,
                                    color: Colors.white),
                              ),
                              onDismissed: (_) async {
                                final messenger = ScaffoldMessenger.of(context);
                                final ok = await c.removeTrack(p.id, t.id);
                                messenger.showSnackBar(SnackBar(
                                    content: Text(ok
                                        ? '«${t.title}» از پلی‌لیست حذف شد.'
                                        : (c.actionError ??
                                            'حذف انجام نشد.'))));
                              },
                              child: TrackTile(
                                track: t,
                                onTap: () =>
                                    music.playQueue(tracks, initialIndex: i),
                                onAddToPlaylist: () =>
                                    showAddToPlaylistSheet(context, t),
                              ),
                            );
                          },
                        ),
        ),
      ),
    );
  }

  Future<bool?> _editDialog(BuildContext context, Playlist playlist) {
    final name = TextEditingController(text: playlist.name);
    final desc = TextEditingController(text: playlist.description);
    return showDialog<bool>(
      context: context,
      builder: (dialog) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('ویرایش پلی‌لیست'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: InputDecoration(
                    labelText: 'نام پلی‌لیست',
                    filled: true,
                    fillColor: AppColors.darkSurfaceHigh,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: desc,
                maxLines: 2,
                decoration: InputDecoration(
                    labelText: 'توضیحات',
                    filled: true,
                    fillColor: AppColors.darkSurfaceHigh,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none)),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: const Text('انصراف')),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent),
              onPressed: () async {
                if (name.text.trim().isEmpty) return;
                final ok = await context.read<PlaylistController>()
                    .update(playlist.id, name.text.trim(), desc.text.trim());
                if (dialog.mounted) Navigator.pop(dialog, ok);
              },
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _confirmDelete(BuildContext context, Playlist playlist) {
    return showDialog<bool>(
      context: context,
      builder: (dialog) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف پلی‌لیست'),
          content: Text('پلی‌لیست «${playlist.name}» برای همیشه حذف شود؟'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: const Text('انصراف')),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent),
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('حذف کن')),
          ],
        ),
      ),
    );
  }
}
