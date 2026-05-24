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
}
