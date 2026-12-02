class User {
  const User({
    required this.id,
    required this.username,
    required this.email,
    this.displayName,
    this.avatarUrl,
    this.isVerified = false,
    this.createdAt,
  });

  final int id;
  final String username;
  final String email;
  final String? displayName;
  final String? avatarUrl;
  final bool isVerified;
  final DateTime? createdAt;

  String get nameOrUsername =>
      displayName?.isNotEmpty == true ? displayName! : username;

  factory User.fromJson(Map<String, dynamic> json) {
    var raw = json;
    // Some endpoints wrap the user object, some return it directly.
    if (raw.containsKey('user') && raw['user'] is Map) {
      raw = Map<String, dynamic>.from(raw['user'] as Map);
    }
    return User(
      id: (raw['id'] as num?)?.toInt() ?? 0,
      username: raw['username'] as String? ?? '',
      email: raw['email'] as String? ?? '',
      displayName: raw['display_name'] as String?,
      avatarUrl: raw['avatar_url'] as String?,
      isVerified: raw['is_verified'] as bool? ?? false,
      createdAt: DateTime.tryParse(raw['created_at'] as String? ?? ''),
    );
  }
}

class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.coverUrl,
    required this.duration,
    required this.streamUrl,
    this.isFavorite = false,
  });

  final String id;
  final String title;
  final String artist;
  final String album;
  final String coverUrl;
  final int duration; // seconds
  final String streamUrl;
  final bool isFavorite;

  Track copyWith({bool? isFavorite}) => Track(
        id: id,
        title: title,
        artist: artist,
        album: album,
        coverUrl: coverUrl,
        duration: duration,
        streamUrl: streamUrl,
        isFavorite: isFavorite ?? this.isFavorite,
      );

  factory Track.fromJson(Map<String, dynamic> json) => Track(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        artist: json['artist'] as String? ?? '',
        album: json['album'] as String? ?? '',
        coverUrl: json['cover_url'] as String? ?? '',
        duration: (json['duration'] as num?)?.toInt() ?? 0,
        streamUrl: json['stream_url'] as String? ?? '',
        isFavorite: json['is_favorite'] as bool? ?? false,
      );
}

class PlaylistTrack {
  const PlaylistTrack({required this.track, required this.position});

  final Track track;
  final int position;

  factory PlaylistTrack.fromJson(Map<String, dynamic> json) => PlaylistTrack(
        track: Track.fromJson(json),
        position: (json['position'] as num?)?.toInt() ?? 0,
      );
}

class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    required this.description,
    required this.isPublic,
    required this.trackCount,
    required this.createdAt,
    this.updatedAt,
    this.tracks = const [],
  });

  final int id;
  final String name;
  final String description;
  final bool isPublic;
  final int trackCount;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final List<PlaylistTrack> tracks;

  factory Playlist.fromJson(Map<String, dynamic> json) => Playlist(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String? ?? '',
        description: json['description'] as String? ?? '',
        isPublic: json['is_public'] as bool? ?? false,
        trackCount: (json['track_count'] as num?)?.toInt() ?? 0,
        createdAt:
            DateTime.tryParse(json['created_at'] as String? ?? '') ??
                DateTime.now(),
        updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
        tracks: (json['tracks'] as List<dynamic>? ?? const [])
            .map((t) => PlaylistTrack.fromJson(Map<String, dynamic>.from(t)))
            .toList(),
      );
}

class Paginated<T> {
  const Paginated({
    required this.count,
    required this.next,
    required this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<T> results;

  bool get hasMore => next != null;

  factory Paginated.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    return Paginated<T>(
      count: (json['count'] as num?)?.toInt() ?? 0,
      next: json['next'] as String?,
      previous: json['previous'] as String?,
      results: (json['results'] as List<dynamic>? ?? const [])
          .map((e) => fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class TokenPair {
  const TokenPair({required this.access, required this.refresh});

  final String access;
  final String refresh;

  factory TokenPair.fromJson(Map<String, dynamic> json) => TokenPair(
        access: json['access'] as String? ?? '',
        refresh: json['refresh'] as String? ?? '',
      );
}

class LoginResponse {
  const LoginResponse(
      {required this.access, required this.refresh, required this.user});

  final String access;
  final String refresh;
  final User user;

  factory LoginResponse.fromJson(Map<String, dynamic> json) => LoginResponse(
        access: json['access'] as String? ?? '',
        refresh: json['refresh'] as String? ?? '',
        user: User.fromJson(json),
      );
}
