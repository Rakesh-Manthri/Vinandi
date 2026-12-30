import 'package:just_audio/just_audio.dart';
import 'package:audio_service/audio_service.dart';
import '../di/service_locator.dart';
import '../models/track.dart';
import 'playlist_service.dart';
import 'download_service.dart';
import 'youtube_service.dart';
import 'yt_audio_source.dart';

abstract interface class MusicProvider {
  bool get canDownload;
  Future<List<MusicTrack>> search(String query);
  Future<MusicTrack> metadata(MusicTrack track);
  AudioSource resolve(MusicTrack track, MediaItem item);
}

MusicProvider providerFor(String provider) => switch (provider) {
  'youtube' => YouTubeProvider(),
  'local' => LocalProvider(),
  _ => throw UnsupportedError('Music source unavailable: $provider'),
};

class YouTubeProvider implements MusicProvider {
  @override
  bool get canDownload => true;
  @override
  Future<List<MusicTrack>> search(String query) =>
      getIt<YouTubeService>().musicSearch(query);
  @override
  Future<MusicTrack> metadata(MusicTrack track) async {
    if (track.durationMs != null) return track;
    final duration = await getIt<YouTubeService>().durationFor(track.sourceId);
    return MusicTrack.fromJson({...track.toJson(), 'durationMs': duration});
  }

  @override
  AudioSource resolve(MusicTrack track, MediaItem item) => YouTubeAudioSource(
    videoId: track.sourceId,
    quality: getIt<PlaylistService>().audioQualityNotifier.value.toLowerCase(),
    tag: item,
  );
}

class LocalProvider implements MusicProvider {
  @override
  bool get canDownload => false;
  @override
  Future<List<MusicTrack>> search(String query) async {
    final library = getIt<PlaylistService>();
    return filterLocalTracks([
      ...await getIt<DownloadService>().getDownloadedTracks(),
      ...library.favoritesNotifier.value,
      ...library.playlistsNotifier.value.values.expand((songs) => songs),
      ...library.historyNotifier.value,
    ], query);
  }

  @override
  Future<MusicTrack> metadata(MusicTrack track) async => track;
  @override
  AudioSource resolve(MusicTrack track, MediaItem item) {
    if (track.isAsset) return AudioSource.asset(track.url, tag: item);
    final url = Uri.parse(track.url);
    return AudioSource.uri(
      url.hasScheme ? url : Uri.file(track.url),
      tag: item,
    );
  }
}

List<MusicTrack> filterLocalTracks(Iterable<MusicTrack> tracks, String query) {
  final terms = query.trim().toLowerCase().split(RegExp(r'\s+'));
  final seen = <String>{};
  return tracks.where((track) {
    if (track.provider != 'local' || !seen.add(track.url)) return false;
    final fields = [
      track.title, track.artist, track.album, track.genre, track.folder,
    ].whereType<String>().join(' ').toLowerCase();
    return terms.every(fields.contains);
  }).toList();
}
