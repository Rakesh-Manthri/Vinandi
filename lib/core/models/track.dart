class MusicTrack {
  final String id;
  final String title;
  final String artist;
  final String url;
  final String artUrl;
  final bool isAsset;
  final bool isYouTube;

  const MusicTrack({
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
