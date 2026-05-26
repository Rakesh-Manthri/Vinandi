import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../models/track.dart';
import 'yt_audio_source.dart';

class MyAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  // FIXED: Configure just_audio's native underlying network engine globally
  final _player = AudioPlayer(
    userAgent:
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
  );

  bool _isResolvingStream = false;

  AudioPlayer get player => _player;

  MyAudioHandler() {
    _player.playbackEventStream
        .map(_transformEvent)
        .listen(
          playbackState.add,
          onError: (Object e, StackTrace st) {
            debugPrint('Playback event stream error: $e');
          },
        );

    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        stop();
      }
    });
  }

  Uri? _safeParseUri(String raw) {
    if (raw.isEmpty) return null;
    try {
      return Uri.parse(raw);
    } catch (_) {
      return null;
    }
  }
  
  /// Extracts a YouTube video ID from a full URL (or returns the original string if parsing fails).
  String _extractVideoId(String url) {
    try {
      final uri = Uri.parse(url);
      // Short link like youtu.be/VIDEO_ID
      if (uri.host.contains('youtu.be')) {
        return uri.pathSegments.isNotEmpty ? uri.pathSegments.last : url;
      }
      // Standard link with ?v=VIDEO_ID
      final v = uri.queryParameters['v'];
      if (v != null && v.isNotEmpty) return v;
    } catch (_) {}
    // Fallback: return original string (service will handle it)
    return url;
  }

  Future<void> playTrack(MusicTrack track) async {
    try {
      final mediaItemValue = MediaItem(
        id: track.id,
        album: 'Vinandi',
        title: track.title,
        artist: track.artist,
        artUri: _safeParseUri(track.artUrl),
        extras: {
          'url': track.url,
          'isAsset': track.isAsset,
          'isYouTube': track.isYouTube,
        },
      );

      mediaItem.add(mediaItemValue);

      AudioSource source;
      if (track.isYouTube) {
        _isResolvingStream = true;

        playbackState.add(
          playbackState.value.copyWith(
            processingState: AudioProcessingState.loading,
          ),
        );

        debugPrint('🎵 Building YouTubeAudioSource for "${track.title}"');

        // Use YouTubeAudioSource — streams bytes directly through just_audio,
        // bypassing ExoPlayer's HTTP client. This avoids YouTube 403 errors
        // caused by ExoPlayer's non-browser User-Agent.
        source = YouTubeAudioSource(
          videoId: _extractVideoId(track.url),
          quality: 'high',
          tag: mediaItemValue,
        );
        _isResolvingStream = false;
      } else if (track.isAsset) {
        source = AudioSource.asset(track.url, tag: mediaItemValue);
      } else if (track.url.startsWith('http')) {
        source = AudioSource.uri(Uri.parse(track.url), tag: mediaItemValue);
      } else {
        source = AudioSource.uri(Uri.file(track.url), tag: mediaItemValue);
      }

      debugPrint('🎵 Setting audio source…');
      await _player.setAudioSource(source);
      debugPrint('🎵 Starting playback…');
      await play();
      debugPrint('🎵 Playback started ✓');
    } catch (e) {
      _isResolvingStream = false;
      debugPrint('❌ MyAudioHandler.playTrack failed: $e');
      playbackState.add(
        playbackState.value.copyWith(
          errorMessage: e.toString(),
          processingState: AudioProcessingState.idle,
        ),
      );
    }
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> stop() async {
    _isResolvingStream = false;
    await _player.stop();
  }

  PlaybackState _transformEvent(PlaybackEvent event) {
    final currentProcessingState = _isResolvingStream
        ? AudioProcessingState.loading
        : (const {
                ProcessingState.idle: AudioProcessingState.idle,
                ProcessingState.loading: AudioProcessingState.loading,
                ProcessingState.buffering: AudioProcessingState.buffering,
                ProcessingState.ready: AudioProcessingState.ready,
                ProcessingState.completed: AudioProcessingState.completed,
              }[_player.processingState] ??
              AudioProcessingState.idle);

    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (_player.playing) MediaControl.pause else MediaControl.play,
        MediaControl.stop,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 3],
      processingState: currentProcessingState,
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: event.currentIndex,
    );
  }
}

/// Helper extension to map MediaItem back to MusicTrack
extension MediaItemMapper on MediaItem {
  MusicTrack toMusicTrack() {
    return MusicTrack(
      id: id,
      title: title,
      artist: artist ?? 'Unknown Artist',
      url: extras?['url'] as String? ?? '',
      artUrl: artUri?.toString() ?? '',
      isAsset: extras?['isAsset'] as bool? ?? false,
      isYouTube: extras?['isYouTube'] as bool? ?? false,
    );
  }
}
