import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:soundify/core/errors.dart';
import 'package:soundify/core/validators.dart';
import 'package:soundify/features/music/data/models.dart';

/// Unit tests for the parts that do not need a device: validation, JSON
/// parsing of real server responses, and error mapping.
void main() {
  group('Validators', () {
    test('email', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.email('user@example.com'), isNull);
    });
    test('password needs 8 characters', () {
      expect(Validators.password('short'), isNotNull);
      expect(Validators.password('longenough'), isNull);
    });
    test('password confirmation must match', () {
      expect(Validators.passwordMatch('abcdefgh', 'abcdefgX'), isNotNull);
      expect(Validators.passwordMatch('abcdefgh', 'abcdefgh'), isNull);
    });
    test('username', () {
      expect(Validators.username('ab'), isNotNull);
      expect(Validators.username('bad name'), isNotNull);
      expect(Validators.username('good_name1'), isNull);
    });
  });

  group('Models (shapes copied from the live API, 2 Dec 2026)', () {
    test('track', () {
      final t = Track.fromJson({
        'id': 'MLHIUJCABPR4EREK2ZH4K3WSP5RUPMTI',
        'title': 'Ye Chizi Begoo',
        'artist': 'Amir Tataloo',
        'album': 'Tatality',
        'cover_url': 'https://example.com/c.jpg',
        'duration': 238,
        'stream_url': 'https://soundify.easyfound.ir/api/v1/tracks/x/stream/',
        'is_favorite': true,
      });
      expect(t.duration, 238);
      expect(t.isFavorite, isTrue);
      expect(t.copyWith(isFavorite: false).isFavorite, isFalse);
    });
    test('paginated tracks', () {
      final p = Paginated<Track>.fromJson({
        'count': 652,
        'next': 'https://soundify.easyfound.ir/api/v1/tracks?page=2',
        'previous': null,
        'results': [
          {'id': 'a', 'title': 'A', 'duration': 10},
        ],
      }, Track.fromJson);
      expect(p.count, 652);
      expect(p.hasMore, isTrue);
      expect(p.results.single.title, 'A');
    });
    test('login response carries tokens and the user', () {
      final r = LoginResponse.fromJson({
        'access': 'acc',
        'refresh': 'ref',
        'user': {'id': 55, 'username': 'demo', 'email': 'd@x.io'},
      });
      expect(r.access, 'acc');
      expect(r.user.id, 55);
      expect(r.user.nameOrUsername, 'demo');
    });
    test('playlist detail with tracks', () {
      final p = Playlist.fromJson({
        'id': 65,
        'name': 'Test',
        'description': 'x',
        'track_count': 1,
        'created_at': '2026-12-02 14:10:46',
        'tracks': [
          {'id': 'a', 'title': 'A', 'position': 0},
        ],
      });
      expect(p.trackCount, 1);
      expect(p.tracks.single.track.id, 'a');
    });
  });

  group('Error mapping', () {
    DioException fake(int status, Map<String, dynamic> body) {
      final req = RequestOptions(path: '/auth/login');
      return DioException(
        requestOptions: req,
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: req, statusCode: status, data: body),
      );
    }

    test('server error codes become Persian messages', () {
      final e = ApiException.fromDio(fake(400, {
        'error': {
          'code': 'invalid_credentials',
          'message': 'Email or password is incorrect.',
          'details': {},
        }
      }));
      expect(e.code, 400);
      expect(e.message, 'ایمیل یا رمز عبور اشتباه است.');
    });
    test('unknown codes keep the server message', () {
      final e = ApiException.fromDio(
          fake(418, {'error': {'code': 'teapot', 'message': 'I am a teapot'}}));
      expect(e.message, 'I am a teapot');
    });
    test('timeouts are network errors', () {
      final e = ApiException.fromDio(DioException(
          requestOptions: RequestOptions(path: '/tracks'),
          type: DioExceptionType.connectionTimeout));
      expect(e.isNetworkError, isTrue);
    });
  });
}
