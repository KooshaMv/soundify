import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:soundify/core/theme.dart';
import 'package:soundify/core/errors.dart';
import 'package:soundify/core/widgets/states.dart';
import 'package:soundify/features/music/data/models.dart';
import 'package:soundify/features/music/music_controller.dart';
import 'package:soundify/features/music/widgets/track_tile.dart';
import 'package:soundify/features/playlists/add_to_playlist_sheet.dart';

/// صفحه اصلی: کاروسل «منتخب‌ها» + لیست همه آهنگ‌ها.
/// وضعیت‌های Loading / Empty / Error (با دکمه تلاش مجدد) مدیریت شده‌اند.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin {
  List<Track> _featured = [];
  List<Track> _all = [];
  ViewState _featuredState = ViewState.loading;
  ViewState _allState = ViewState.loading;
  String? _error;
  int _page = 1;
  int _total = 0;
  bool _hasMore = false;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = context.read<MusicController>().repository;
    setState(() => _featuredState = ViewState.loading);
    final featured = await repo.getFeaturedTracks();
    if (!mounted) return;
    setState(() {
      _featuredState =
          featured is Success ? ViewState.done : ViewState.error;
      _featured = featured is Success
          ? (featured as Success).value.results
          : [];
    });

    setState(() => _allState = ViewState.loading);
    final all = await repo.getTracks();
    if (!mounted) return;
    setState(() {
      _page = 1;
      switch (all) {
        case Success(:final value):
          _allState = ViewState.done;
          _all = value.results;
          _total = value.count;
          _hasMore = value.hasMore;
        case Failure(:final error):
          _allState = ViewState.error;
          _all = [];
          _error = error.message;
      }
    });
  }

  /// Infinite scroll: the next page loads when the list nears its end.
  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _allState != ViewState.done) return;
    setState(() => _loadingMore = true);
    final next = await context
        .read<MusicController>()
        .repository
        .getTracks(page: _page + 1);
    if (!mounted) return;
    setState(() {
      _loadingMore = false;
      if (next case Success(:final value)) {
        _page += 1;
        _all = [..._all, ...value.results];
        _hasMore = value.hasMore;
      }
    });
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final music = context.watch<MusicController>();
    return Scaffold(
      appBar: AppBar(title: const Text('ساندیفای')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.extentAfter < 600) _loadMore();
            return false;
          },
          child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          children: [
            const Text(
              'منتخب‌ها',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.darkText,
              ),
            ),
            const SizedBox(height: 12),
            _featuredSection(music),
            const SizedBox(height: 26),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'همه آهنگ‌ها',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkText,
                  ),
                ),
                Text(
                  '${_total > 0 ? _total : _all.length} آهنگ',
                  style: const TextStyle(
                      color: AppColors.darkMuted, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _allTracksSection(music),
            if (_loadingMore)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                    child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.4))),
              ),
          ],
          ),
        ),
      ),
    );
  }

  Widget _featuredSection(MusicController music) {
    switch (_featuredState) {
      case ViewState.loading:
        return const LoadingBox();
      case ViewState.error:
        return ErrorBox(
            message: _error ?? 'خطا در دریافت آهنگ‌ها', onRetry: _load);
      case ViewState.empty:
      case ViewState.done when _featured.isEmpty:
        return const EmptyBox(
            text: 'آهنگی برای نمایش نیست.', icon: Icons.music_note_rounded);
      case ViewState.idle:
        return const SizedBox.shrink();
      case ViewState.done:
        return SizedBox(
          height: 235,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _featured.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, i) {
              final t = _featured[i];
              return SizedBox(
                width: 158,
                child: GestureDetector(
                  onTap: () => music.playQueue(_featured, initialIndex: i),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          children: [
                            CachedNetworkImage(
                              imageUrl: t.coverUrl,
                              height: 158,
                              width: 158,
                              fit: BoxFit.cover,
                              errorWidget: (_, _, _) => Container(
                                height: 158,
                                width: 158,
                                color: AppColors.darkSurfaceHigh,
                                child: const Icon(Icons.music_note_rounded,
                                    color: AppColors.darkMuted, size: 36),
                              ),
                            ),
                            if (music.current?.id == t.id && music.isPlaying)
                              Positioned.fill(
                                child: Container(
                                  color: Colors.black38,
                                  child: const Icon(Icons.graphic_eq_rounded,
                                      color: AppColors.accent, size: 40),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        t.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.darkText,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        t.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.darkMuted, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
    }
  }

  Widget _allTracksSection(MusicController music) {
    switch (_allState) {
      case ViewState.loading:
        return const LoadingBox();
      case ViewState.error:
        return ErrorBox(
            message: _error ?? 'خطا در دریافت آهنگ‌ها', onRetry: _load);
      case ViewState.empty:
      case ViewState.done when _all.isEmpty:
        return const EmptyBox(
            text: 'آهنگی برای نمایش نیست.', icon: Icons.music_note_rounded);
      case ViewState.idle:
        return const SizedBox.shrink();
      case ViewState.done:
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _all.length,
          itemBuilder: (context, i) {
            final t = _all[i];
            return TrackTile(
              track: t,
              onTap: () => music.playQueue(_all, initialIndex: i),
              onAddToPlaylist: () => showAddToPlaylistSheet(context, t),
            );
          },
        );
    }
  }
}
