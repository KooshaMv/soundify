import 'package:flutter/foundation.dart';

import 'package:soundify/core/errors.dart';
import 'package:soundify/features/music/data/models.dart';
import 'package:soundify/features/playlists/playlist_repository.dart';

/// پلی‌لیست‌های کاربر: ساخت، حذف، ویرایش، افزودن/حذف ترک، وضعیت‌های
/// loading / empty / error در همه‌جا مدیریت می‌شود.
class PlaylistController extends ChangeNotifier {
  final PlaylistRepository _repo = PlaylistRepository();

  List<Playlist> list = [];
  bool loading = false;
  /// Error of the last list load (shown as the list's error state).
  String? error;

  /// Error of the last action (create, add, remove, …); shown as a message,
  /// never instead of the list.
  String? actionError;
  Playlist? currentDetail;
  bool detailLoading = false;
  String? detailError;

  bool get hasPlaylists => list.isNotEmpty;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    final r = await _repo.getPlaylists();
    loading = false;
    switch (r) {
      case Success(:final value):
        list = value.results;
      case Failure(:final error):
        this.error = error.message;
    }
    notifyListeners();
  }

  /// Creates a playlist and returns it (null on failure, see [error]).
  Future<Playlist?> create(String name, String description) async {
    final r = await _repo.createPlaylist(name, description);
    switch (r) {
      case Success(:final value):
        await load();
        return value;
      case Failure(:final error):
        actionError = error.message;
        notifyListeners();
        return null;
    }
  }

  /// Called on logout.
  void reset() {
    list = [];
    currentDetail = null;
    error = null;
    notifyListeners();
  }

  Future<bool> delete(int id) async {
    final r = await _repo.deletePlaylist(id);
    if (r is Success) {
      list = [...list]..removeWhere((p) => p.id == id);
      notifyListeners();
      return true;
    }
    actionError = (r as Failure).error.message;
    notifyListeners();
    return false;
  }

  Future<void> open(int id) async {
    detailLoading = true;
    detailError = null;
    currentDetail = null;
    notifyListeners();
    final r = await _repo.getPlaylist(id);
    detailLoading = false;
    switch (r) {
      case Success(:final value):
        currentDetail = value;
      case Failure(:final error):
        detailError = error.message;
    }
    notifyListeners();
  }

  Future<bool> update(int id, String name, String description) async {
    final r = await _repo.updatePlaylist(id, name: name, description: description);
    if (r is Success) {
      final updated = (r as Success).value;
      final i = list.indexWhere((p) => p.id == id);
      if (i >= 0) list[i] = updated;
      currentDetail = updated;
      notifyListeners();
      return true;
    }
    actionError = (r as Failure).error.message;
    notifyListeners();
    return false;
  }

  Future<bool> addTrack(int playlistId, String trackId) async {
    final r = await _repo.addTrackToPlaylist(playlistId, trackId);
    if (r is Success) {
      final i = list.indexWhere((p) => p.id == playlistId);
      if (i >= 0) {
        list[i] = list[i].copyWith(trackCount: list[i].trackCount + 1);
      }
      notifyListeners();
      if (currentDetail?.id == playlistId) await open(playlistId);
      return true;
    }
    actionError = (r as Failure).error.message;
    notifyListeners();
    return false;
  }

  /// Removes the track at once (a swiped row must leave the list in the
  /// same frame) and puts it back if the server refuses.
  Future<bool> removeTrack(int playlistId, String trackId) async {
    final before = currentDetail;
    final i = list.indexWhere((p) => p.id == playlistId);
    if (i >= 0) {
      list[i] = list[i].copyWith(trackCount: list[i].trackCount - 1);
    }
    if (currentDetail?.id == playlistId) {
      currentDetail = currentDetail!.copyWith(
          tracks: currentDetail!.tracks
              .where((t) => t.track.id != trackId)
              .toList());
    }
    notifyListeners();
    final r = await _repo.removeTrackFromPlaylist(playlistId, trackId);
    if (r is Success) return true;
    if (i >= 0) {
      list[i] = list[i].copyWith(trackCount: list[i].trackCount + 1);
    }
    if (before?.id == playlistId) currentDetail = before;
    actionError = (r as Failure).error.message;
    notifyListeners();
    return false;
  }
}

extension PlaylistCopy on Playlist {
  Playlist copyWith({int? trackCount, List<PlaylistTrack>? tracks}) => Playlist(
        id: id,
        name: name,
        description: description,
        isPublic: isPublic,
        trackCount: trackCount ?? this.trackCount,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
        tracks: tracks ?? this.tracks,
      );
}
