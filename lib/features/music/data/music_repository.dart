import 'package:soundify/core/config.dart';
import 'package:soundify/core/errors.dart';
import 'package:soundify/core/network/api_client.dart';
import 'package:soundify/features/music/data/models.dart';

/// Catalog, search and favorites — all the track-related endpoints.
class MusicRepository {
  final _dio = ApiClient.instance.dio;

  Future<Result<Paginated<Track>>> getTracks({int page = 1}) async =>
      guard(() async {
        final r = await _dio.get('/tracks',
            queryParameters: {'page': page, 'page_size': AppConfig.pageSize});
        return Paginated<Track>.fromJson(
            r.data as Map<String, dynamic>, Track.fromJson);
      });

  Future<Result<Paginated<Track>>> getFeaturedTracks() async => guard(() async {
        final r = await _dio.get('/tracks/featured',
            queryParameters: {'page_size': AppConfig.pageSize});
        return Paginated<Track>.fromJson(
            r.data as Map<String, dynamic>, Track.fromJson);
      });

  Future<Result<Track>> getTrack(String id) async => guard(() async {
        final r = await _dio.get('/tracks/$id');
        return Track.fromJson(r.data as Map<String, dynamic>);
      });

  Future<Result<List<Track>>> search(String query) async => guard(() async {
        final r = await _dio
            .get('/tracks', queryParameters: {'q': query, 'page_size': 50});
        return Paginated<Track>.fromJson(
                r.data as Map<String, dynamic>, Track.fromJson)
            .results;
      });

  Future<Result<Paginated<Track>>> getFavorites({int page = 1}) async =>
      guard(() async {
        final r = await _dio.get('/favorites',
            queryParameters: {'page': page, 'page_size': AppConfig.pageSize});
        return Paginated<Track>.fromJson(
            r.data as Map<String, dynamic>, Track.fromJson);
      });

  /// The server answers `{message, track_id, is_favorite}`, not a track.
  Future<Result<void>> addFavorite(String trackId) async =>
      guard(() => _dio.post('/favorites', data: {'track_id': trackId}));

  Future<Result<void>> removeFavorite(String trackId) async =>
      guard(() => _dio.delete('/favorites/$trackId'));
}
