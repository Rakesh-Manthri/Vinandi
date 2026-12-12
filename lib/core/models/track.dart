class MusicTrack {
  final String id;
  final String title;
  final String artist;
  final String url;
  final String artUrl;
  final bool isAsset;
  final bool isYouTube;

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
    this.isYouTube = false,
  });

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
      isYouTube: json['isYouTube'] as bool? ?? false,
    );
  }
}
