import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:soundify/core/theme.dart';
import 'package:soundify/core/errors.dart';
import 'package:soundify/core/widgets/states.dart';
import 'package:soundify/features/music/data/models.dart';
import 'package:soundify/features/music/music_controller.dart';
import 'package:soundify/features/music/widgets/track_tile.dart';
import 'package:soundify/features/playlists/add_to_playlist_sheet.dart';

/// جست‌وجوی زنده با Debounce: فقط ۴۰۰ms بعد از آخرین تایپ درخواست می‌فرستد.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with AutomaticKeepAliveClientMixin {
  final _query = TextEditingController();
  Timer? _debounce;
  List<Track> _results = [];
  ViewState _state = ViewState.idle;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onChanged(String q) {
    _debounce?.cancel();
    if (q.trim().isEmpty) {
      setState(() {
        _results = [];
        _state = ViewState.idle;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(q));
  }

  Future<void> _search(String q) async {
    setState(() => _state = ViewState.loading);
    final result =
        await context.read<MusicController>().repository.search(q.trim());
    setState(() {
      _state = result is Success ? ViewState.done : ViewState.error;
      _results = result is Success ? (result as Success).value : [];
      _error = result is Failure ? (result as Failure).error.message : null;
    });
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final music = context.watch<MusicController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('جست‌وجو'),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            TextField(
              controller: _query,
              autofocus: false,
              onChanged: _onChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'نام آهنگ یا خواننده…',
                prefixIcon: const Icon(Icons.search_rounded,
                    color: AppColors.darkMuted),
                filled: true,
                fillColor: AppColors.darkSurfaceHigh,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                      const BorderSide(color: AppColors.accent, width: 1.6),
                ),
              ),
            ),
            const SizedBox(height: 14),
            switch (_state) {
              ViewState.idle => const Expanded(
                  child: Center(
                      child: Text('نام آهنگ یا خواننده‌ای را جست‌وجو کنید…',
                          style: TextStyle(
                              color: AppColors.darkMuted, fontSize: 14)))),
              ViewState.loading => const Expanded(
                  child: Center(child: CircularProgressIndicator())),
              ViewState.error => Expanded(
                  child: ErrorBox(
                      message: _error ?? 'خطا', onRetry: () => _search(_query.text))),
              ViewState.empty => const Expanded(
                  child: EmptyBox(
                      text: 'چیزی پیدا نشد.', icon: Icons.search_off_rounded)),
              ViewState.done => Expanded(
                  child: _results.isEmpty
                      ? const EmptyBox(text: 'چیزی پیدا نشد.')
                      : ListView.builder(
                          itemCount: _results.length,
                          itemBuilder: (context, i) => TrackTile(
                            track: _results[i],
                            onTap: () =>
                                music.playQueue(_results, initialIndex: i),
                            onAddToPlaylist: () => _openAddSheet(
                                context, _results[i]),
                          ),
                        )),
            },
          ],
        ),
      ),
    );
  }

  Future<void> _openAddSheet(BuildContext context, Track track) =>
      showAddToPlaylistSheet(context, track);
}
