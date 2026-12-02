import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:soundify/core/theme.dart';
import 'package:soundify/core/widgets/states.dart';
import 'package:soundify/features/music/music_controller.dart';
import 'package:soundify/features/music/widgets/track_tile.dart';
import 'package:soundify/features/playlists/playlist_controller.dart';
import 'package:soundify/features/playlists/playlist_detail_screen.dart';
import 'package:soundify/features/playlists/add_to_playlist_sheet.dart';

/// کتابخانه: تب «پلی‌لیست‌ها» و «علاقه‌مندی‌ها».
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final TabController _tabs =
      TabController(length: 2, vsync: this)..addListener(() => setState(() {}));

  @override
  void initState() {
    super.initState();
    context.read<PlaylistController>().load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final playlists = context.watch<PlaylistController>();
    final music = context.watch<MusicController>();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('کتابخانه'),
          actions: [
            IconButton(
              icon: const Icon(Icons.add_rounded, color: AppColors.accent),
              onPressed: () => _createPlaylist(context),
            ),
          ],
          bottom: TabBar(
            controller: _tabs,
            tabs: const [
              Tab(icon: Icon(Icons.queue_music_rounded), text: 'پلی‌لیست‌ها'),
              Tab(icon: Icon(Icons.favorite_rounded), text: 'علاقه‌مندی‌ها'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabs,
          children: [
            // ---- playlists
            playlists.loading
                ? const LoadingBox()
                : playlists.error != null
                    ? ErrorBox(
                        message: playlists.error!,
                        onRetry: () =>
                            context.read<PlaylistController>().load())
                    : !playlists.hasPlaylists
                        ? const EmptyBox(
                            text: 'هنوز پلی‌لیستی نساخته‌اید.',
                            icon: Icons.queue_music_rounded)
                        : RefreshIndicator(
                            onRefresh: () =>
                                context.read<PlaylistController>().load(),
                            child: ListView.builder(
                              padding:
                                  const EdgeInsets.fromLTRB(8, 8, 8, 110),
                              itemCount: playlists.list.length,
                              itemBuilder: (context, i) {
                                final p = playlists.list[i];
                                return Card(
                                  color: AppColors.darkSurfaceHigh,
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 6),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(16)),
                                  child: ListTile(
                                    leading: const Icon(
                                        Icons.queue_music_rounded,
                                        color: AppColors.accent),
                                    title: Text(p.name),
                                    subtitle: Text(
                                      '${p.trackCount} آهنگ',
                                      style: const TextStyle(
                                          color: AppColors.darkMuted,
                                          fontSize: 12.5),
                                    ),
                                    trailing: const Icon(
                                        Icons.chevron_left_rounded,
                                        color: AppColors.darkMuted),
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                          builder: (_) => PlaylistDetailScreen(
                                              playlist: p)),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
            // ---- favorites
            _FavoritesTab(music: music),
          ],
        ),
      ),
    );
  }
}

Future<void> _createPlaylist(BuildContext context) async {
  final name = TextEditingController();
  final description = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: const Text('پلی‌لیست جدید'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(
                  labelText: 'نام پلی‌لیست',
                  filled: true,
                  fillColor: AppColors.darkSurfaceHigh,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                      borderSide: BorderSide.none)),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: description,
              maxLines: 2,
              decoration: const InputDecoration(
                  labelText: 'توضیحات (اختیاری)',
                  filled: true,
                  fillColor: AppColors.darkSurfaceHigh,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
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
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('ایجاد'),
          ),
        ],
      ),
    ),
  );
  if (ok == true && context.mounted) {
    final c = context.read<PlaylistController>();
    final messenger = ScaffoldMessenger.of(context);
    final created = await c.create(name.text.trim(), description.text.trim());
    messenger.showSnackBar(SnackBar(
        content: Text(created != null
            ? 'پلی‌لیست «${created.name}» ساخته شد.'
            : (c.actionError ?? 'ساخت پلی‌لیست انجام نشد.'))));
  }
}

class _FavoritesTab extends StatelessWidget {
  const _FavoritesTab({required this.music});

  final MusicController music;

  @override
  Widget build(BuildContext context) {
    if (music.favoritesLoading) return const LoadingBox();
    if (music.favoritesError != null) {
      return ErrorBox(
          message: music.favoritesError!, onRetry: music.refreshFavorites);
    }
    final favs = music.favorites;
    if (favs.isEmpty) {
      return const EmptyBox(
          text: 'هنوز آهنگی را لایک نکرده‌اید.', icon: Icons.favorite_rounded);
    }
    return RefreshIndicator(
      onRefresh: music.refreshFavorites,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 110),
        itemCount: favs.length,
        itemBuilder: (context, i) => TrackTile(
          track: favs[i],
          onTap: () => music.playQueue(favs, initialIndex: i),
          onAddToPlaylist: () => showAddToPlaylistSheet(context, favs[i]),
        ),
      ),
    );
  }
}
