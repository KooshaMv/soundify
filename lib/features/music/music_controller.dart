import 'dart:async';

import 'package:flutter/foundation.dart'
    show ChangeNotifier, debugPrint;
import 'package:soundify/core/errors.dart';

import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'package:soundify/features/music/data/models.dart';
import 'package:soundify/features/music/data/music_repository.dart';

/// The heart of the app: one [AudioPlayer] wrapped in a [ChangeNotifier],
/// with a track queue, full playback controls, automatic advance and
/// background playback via [JustAudioBackground] (system notification with
/// cover art, artist and title; play/pause/next/prev from the
/// notification and lock screen all work while the screen is off).
class MusicController extends ChangeNotifier {
  MusicController() {
    _player.playerStateStream.listen((s) {
      isPlaying = s.playing;
      notifyListeners();
    });
    _player.positionStream.listen((p) {
      position = p;
      notifyListeners();
    });
    // Keeps our index in sync when the user skips tracks from the
    // system notification (each queue entry carries its own MediaItem tag,
    // so just_audio_background updates the notification by itself).
    _player.sequenceStateStream.listen((s) {
      if (s.currentIndex != null && s.currentIndex != _index) {
        _index = s.currentIndex!;
        notifyListeners();
      }
    });
    // The whole queue is loaded into the player as one playlist, so it
    // moves to the next track by itself when one ends (honouring shuffle
    // and repeat). At the very end it simply stops.
    _player.processingStateStream.listen((s) {
      if (s == ProcessingState.completed) {
        // End of the queue: stop on the first song, ready to play again.
        final order = _player.effectiveIndices;
        _player.pause();
        _player.seek(Duration.zero, index: order.isEmpty ? 0 : order.first);
      }
      notifyListeners();
    });
  }

  final AudioPlayer _player = AudioPlayer();
  final MusicRepository repository = MusicRepository();

  // ---- Queue ---------------------------------------------------------------
  List<Track> queue = [];
  int _index = -1;
  Track? get current => _index >= 0 && _index < queue.length ? queue[_index] : null;
  int get index => _index;
  bool get hasQueue => queue.isNotEmpty;

  // ---- Playback state ------------------------------------------------------
  bool isPlaying = false;
  Duration position = Duration.zero;
  Duration get duration => _player.duration ?? Duration.zero;
  bool shuffle = false;
  LoopMode loopMode = LoopMode.off;

  // ---- Favorites -----------------------------------------------------------
  final Set<String> favoriteIds = <String>{};
  List<Track> favorites = [];
  bool favoritesLoading = false;
  String? favoritesError;
  bool isFavorite(String trackId) => favoriteIds.contains(trackId);

  /// Called on logout: stops playback and forgets the user's data.
  Future<void> reset() async {
    await stop();
    queue = [];
    favoriteIds.clear();
    favorites = [];
    favoritesError = null;
    notifyListeners();
  }

  Future<void> refreshFavorites() async {
    favoritesLoading = true;
    favoritesError = null;
    notifyListeners();
    final r = await repository.getFavorites();
    favoritesLoading = false;
    switch (r) {
      case Success(:final value):
        favorites = value.results;
        syncFavorites(favorites);
      case Failure(:final error):
        favoritesError = error.message;
    }
    notifyListeners();
  }

  /// Replaces the queue with [tracks] and starts playing [initialIndex].
  Future<void> playQueue(List<Track> tracks, {int initialIndex = 0}) async {
    if (tracks.isEmpty) return;
    queue = List.of(tracks);
    _index = initialIndex.clamp(0, tracks.length - 1);
    await _openCurrent();
    await _player.play();
    notifyListeners();
  }

  /// One queue entry. The MediaItem tag is what the system notification
  /// and lock screen show (cover, title, artist).
  AudioSource _source(Track t) => AudioSource.uri(
        Uri.parse(t.streamUrl),
        tag: MediaItem(
          id: t.id,
          album: t.album,
          title: t.title,
          artist: t.artist,
          artUri: Uri.tryParse(t.coverUrl),
          duration: t.duration > 0 ? Duration(seconds: t.duration) : null,
        ),
      );

  Future<void> _openCurrent() async {
    if (current == null) return;
    try {
      await _player.setAudioSources(
        [for (final t in queue) _source(t)],
        initialIndex: _index,
        initialPosition: Duration.zero,
        preload: true,
      );
    } catch (e) {
      debugPrint('open queue: $e');
      playbackError = 'پخش این آهنگ ممکن نشد؛ اتصال اینترنت را بررسی کنید.';
      notifyListeners();
    }
  }

  /// Set when a track cannot be loaded; the UI shows it once.
  String? playbackError;

  // ---- Controls ------------------------------------------------------------
  Future<void> toggle() async => isPlaying ? _player.pause() : _player.play();

  Future<void> pause() async => _player.pause();

  Future<void> resume() async => _player.play();

  Future<void> stop() async {
    await _player.stop();
    _index = -1;
    notifyListeners();
  }

  /// The queue entry [offset] steps away in play order (shuffle aware).
  /// Unlike just_audio's own next/previous, "repeat one" does not pin the
  /// buttons to the current song: Next always moves on, as in most players.
  int? _neighbour(int offset) {
    final order = _player.effectiveIndices;
    final cur = _player.currentIndex;
    if (order.isEmpty || cur == null) return null;
    var pos = order.indexOf(cur) + offset;
    if (pos < 0 || pos >= order.length) {
      if (loopMode == LoopMode.off) return null;
      pos %= order.length;
    }
    return order[pos];
  }

  Future<void> next() async {
    final i = _neighbour(1);
    if (i == null) return;
    await _player.seek(Duration.zero, index: i);
    await _player.play();
  }

  /// Like most players: restarts the song if it has played more than three
  /// seconds, otherwise goes to the previous one.
  Future<void> previous() async {
    final i = _neighbour(-1);
    if (position > const Duration(seconds: 3) || i == null) {
      await _player.seek(Duration.zero);
    } else {
      await _player.seek(Duration.zero, index: i);
    }
    await _player.play();
  }

  bool get hasNext => _neighbour(1) != null;

  Future<void> seekTo(Duration d) => _player.seek(d);

  Future<void> seekByFraction(double f) =>
      _player.seek(duration * f.clamp(0.0, 1.0));

  Future<void> toggleShuffle() async {
    shuffle = !shuffle;
    if (shuffle) await _player.shuffle();
    await _player.setShuffleModeEnabled(shuffle);
    notifyListeners();
  }

  Future<void> cycleLoop() async {
    switch (loopMode) {
      // Off -> repeat all -> repeat one -> off, as in most players.
      case LoopMode.off:
        loopMode = LoopMode.all;
      case LoopMode.all:
        loopMode = LoopMode.one;
      case LoopMode.one:
        loopMode = LoopMode.off;
    }
    await _player.setLoopMode(loopMode);
    notifyListeners();
  }

  /// Adds [track] right after the current position (play-next).
  Future<void> enqueue(Track track) async {
    if (queue.isEmpty) {
      queue = [track];
      _index = 0;
      await _openCurrent();
      notifyListeners();
    } else if (!queue.any((t) => t.id == track.id)) {
      // Insert without reloading, so the current song keeps playing.
      queue.insert(_index + 1, track);
      await _player.insertAudioSource(_index + 1, _source(track));
      notifyListeners();
    }
  }

  /// Optimistically toggles the heart on [track]; rolls back on failure.
  Future<Result<void>> toggleFavorite(
      Track track, Future<Result<void>> Function() api) async {
    final wasFavorite = favoriteIds.contains(track.id);
    final previousList = favorites;
    if (wasFavorite) {
      favoriteIds.remove(track.id);
      favorites = [...favorites]..removeWhere((t) => t.id == track.id);
    } else {
      favoriteIds.add(track.id);
      // Newest like first, like the server's own list.
      favorites = [track.copyWith(isFavorite: true), ...favorites];
    }
    _patchQueueFavorite(track.id);
    notifyListeners();
    final result = await api();
    // Already in the state we wanted (e.g. liked from another device):
    // keep the new state instead of rolling back.
    if (result case Failure(:final error)
        when error.errorCode == 'already_favorited' || error.code == 404) {
      return const Success(null);
    }
    if (result is Failure) {
      // Roll the optimistic change back if the server refused.
      if (wasFavorite) {
        favoriteIds.add(track.id);
      } else {
        favoriteIds.remove(track.id);
      }
      favorites = previousList;
      _patchQueueFavorite(track.id);
      notifyListeners();
      return Failure(result.error);
    }
    return result;
  }

  void _patchQueueFavorite(String trackId) {
    queue = [
      for (final t in queue)
        t.id == trackId
            ? t.copyWith(isFavorite: favoriteIds.contains(trackId))
            : t,
    ];
  }

  /// Marks favourites from a server list of tracks.
  void syncFavorites(List<Track> tracks) {
    favoriteIds
      ..clear()
      ..addAll(tracks.map((t) => t.id));
    queue = [
      for (final t in queue)
        t.copyWith(isFavorite: favoriteIds.contains(t.id)),
    ];
    notifyListeners();
  }
}

