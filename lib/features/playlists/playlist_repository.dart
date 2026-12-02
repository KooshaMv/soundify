import 'package:soundify/core/errors.dart';
import 'package:soundify/core/network/api_client.dart';
import 'package:soundify/features/music/data/models.dart';
import 'package:soundify/core/config.dart';

/// Playlist CRUD plus add/remove track — the /playlists endpoints.
class PlaylistRepository {
  final _dio = ApiClient.instance.dio;

  Future<Result<Paginated<Playlist>>> getPlaylists({int page = 1}) async =>
      guard(() async {
        final r = await _dio.get('/playlists',
            queryParameters: {'page': page, 'page_size': AppConfig.pageSize});
        return Paginated<Playlist>.fromJson(
            r.data as Map<String, dynamic>, Playlist.fromJson);
      });

  Future<Result<Playlist>> createPlaylist(String name, String description) async =>
      guard(() async {
        final r = await _dio.post('/playlists',
            data: {'name': name, 'description': description});
        return Playlist.fromJson(r.data as Map<String, dynamic>);
      });

  Future<Result<void>> deletePlaylist(int id) async =>
      guard(() => _dio.delete('/playlists/$id'));

  Future<Result<Playlist>> getPlaylist(int id) async => guard(() async {
        final r = await _dio.get('/playlists/$id');
        return Playlist.fromJson(r.data as Map<String, dynamic>);
      });

  Future<Result<Playlist>> updatePlaylist(int id,
      {required String name, required String description}) async => guard(() async {
        final r = await _dio.patch('/playlists/$id',
            data: {'name': name, 'description': description});
        return Playlist.fromJson(r.data as Map<String, dynamic>);
      });

  Future<Result<void>> addTrackToPlaylist(int playlistId, String trackId) async =>
      guard(() => _dio.post('/playlists/$playlistId/tracks',
          data: {'track_id': trackId}));

  Future<Result<void>> removeTrackFromPlaylist(
      int playlistId, String trackId) async =>
      guard(() => _dio.delete('/playlists/$playlistId/tracks/$trackId'));
}
