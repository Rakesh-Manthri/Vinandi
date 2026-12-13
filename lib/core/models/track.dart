class MusicTrack {
  final String id;
  final String title;
  final String artist;
  final String url;
  final String artUrl;
  final bool isAsset;
  final String provider;
  final String? _sourceId;
  bool get isYouTube => provider == 'youtube';
  String get sourceId {
    if (_sourceId != null) return _sourceId;
    if (!isYouTube) return id;
    final uri = Uri.tryParse(url);
    return uri?.queryParameters['v'] ??
        (uri?.host == 'youtu.be' ? uri!.pathSegments.lastOrNull : null) ??
        id;
  }

  final String? album;
  final int? durationMs;
  final String? genre;
  final int? year;
  final String? folder;
  final String? artistId;
  final String? albumId;

  const MusicTrack({
    this.album,
    this.durationMs,
    this.genre,
    this.year,
    this.folder,
    this.artistId,
    this.albumId,
    required this.id,
    required this.title,
    required this.artist,
    required this.url,
    required this.artUrl,
    this.isAsset = false,
    bool isYouTube = false,
    String? provider,
    String? sourceId,
  }) : provider = provider ?? (isYouTube ? 'youtube' : 'local'),
       _sourceId = sourceId;

  Map<String, dynamic> toJson() {
    return {
      'album': album,
      'durationMs': durationMs,
      'genre': genre,
      'year': year,
      'folder': folder,
      'artistId': artistId,
      'albumId': albumId,
      'id': id,
      'title': title,
      'artist': artist,
      'url': url,
      'artUrl': artUrl,
      'isAsset': isAsset,
      'isYouTube': isYouTube,
      'provider': provider,
      'sourceId': sourceId,
    };
  }

  factory MusicTrack.fromJson(Map<String, dynamic> json) {
    return MusicTrack(
      album: json['album'] as String?,
      durationMs: json['durationMs'] as int?,
      genre: json['genre'] as String?,
      year: json['year'] as int?,
      folder: json['folder'] as String?,
      artistId: json['artistId'] as String?,
      albumId: json['albumId'] as String?,
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      artist: json['artist'] as String? ?? '',
      url: json['url'] as String? ?? '',
      artUrl: json['artUrl'] as String? ?? '',
      isAsset: json['isAsset'] as bool? ?? false,
      provider: json['provider'] as String?,
      sourceId: json['sourceId'] as String?,
      isYouTube: json['isYouTube'] as bool? ?? false,
    );
  }
}
