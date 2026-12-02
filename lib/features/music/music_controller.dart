import 'dart:async';

import 'package:flutter/foundation.dart'
    show ChangeNotifier, kIsWeb, debugPrint;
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
    _player.processingStateStream.listen((s) {
      if (s == ProcessingState.completed &&
          _index >= 0 &&
          _index < queue.length - 1) {
        _index += 1;
        _openCurrent();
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

  Future<void> _openCurrent() async {
    if (current == null) return;
    await _player.setAudioSources(
      [
        for (final t in queue)
          AudioSource.uri(
            Uri.parse(t.streamUrl),
            tag: MediaItem(
              id: t.id,
              album: t.album,
              title: t.title,
              artist: t.artist,
              artUri: Uri.tryParse(t.coverUrl),
              duration: t.duration > 0 ? Duration(seconds: t.duration) : null,
            ),
          ),
      ],
      initialIndex: _index,
      initialPosition: Duration.zero,
      preload: true,
    );
  }

  // ---- Controls ------------------------------------------------------------
  Future<void> toggle() async => isPlaying ? _player.pause() : _player.play();

  Future<void> pause() async => _player.pause();

  Future<void> resume() async => _player.play();

  Future<void> stop() async {
    await _player.stop();
    _index = -1;
    notifyListeners();
  }

  Future<void> next() async {
    if (_index < queue.length - 1) {
      _index += 1;
      await _openCurrent();
      await _player.play();
      notifyListeners();
    }
  }

  Future<void> previous() async {
    if (_index > 0) {
      _index -= 1;
      await _openCurrent();
      await _player.play();
      notifyListeners();
    }
  }

  Future<void> seekTo(Duration d) => _player.seek(d);

  Future<void> seekByFraction(double f) =>
      _player.seek(duration * f.clamp(0.0, 1.0));

  Future<void> toggleShuffle() async {
    shuffle = !shuffle;
    await _player.setShuffleModeEnabled(shuffle);
    notifyListeners();
  }

  Future<void> cycleLoop() async {
    switch (loopMode) {
      case LoopMode.off:
        loopMode = LoopMode.one;
      case LoopMode.all:
        loopMode = LoopMode.off;
      case LoopMode.one:
        loopMode = LoopMode.all;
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
      queue.insert(_index + 1, track);
      await _openCurrent();
      notifyListeners();
    }
  }

  /// Optimistically toggles the heart on [track]; rolls back on failure.
  Future<Result<void>> toggleFavorite(
      Track track, Future<Result<void>> Function() api) async {
    final wasFavorite = favoriteIds.contains(track.id);
    if (wasFavorite) {
      favoriteIds.remove(track.id);
    } else {
      favoriteIds.add(track.id);
    }
    _patchQueueFavorite(track.id);
    notifyListeners();
    final result = await api();
    if (result is Failure) {
      // Roll the optimistic change back if the server refused.
      if (wasFavorite) {
        favoriteIds.add(track.id);
      } else {
        favoriteIds.remove(track.id);
      }
      _patchQueueFavorite(track.id);
      notifyListeners();
      return Failure(result.error);
    }
    return result;
  }

  void _patchQueueFavorite(String trackId) {
    queue = [
      for (final t in queue)
        t.id == trackId ? t.copyWith(isFavorite: !t.isFavorite) : t,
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

extension<T> on List<T> {
  Iterable<(int, T)> get indexed sync* {
    for (var i = 0; i < length; i++) {
      yield (i, this[i]);
    }
  }
}
