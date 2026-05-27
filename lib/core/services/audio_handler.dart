import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../models/track.dart';
import 'yt_audio_source.dart';
import '../di/service_locator.dart';
import 'playlist_service.dart';
import 'youtube_service.dart';

class MyAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  // FIXED: Configure just_audio's native underlying network engine globally
  final _player = AudioPlayer(
    userAgent:
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
  );

  bool _isResolvingStream = false;

  AudioPlayer get player => _player;

  // ignore: deprecated_member_use
  final _playlist = ConcatenatingAudioSource(children: []);

  MyAudioHandler() {
    _player.setAudioSource(_playlist);
    
    _player.currentIndexStream.listen((index) {
      if (index != null && index < queue.value.length) {
        mediaItem.add(queue.value[index]);
      }
    });
    _player.playbackEventStream
        .map(_transformEvent)
        .listen(
          playbackState.add,
          onError: (Object e, StackTrace st) {
            debugPrint('Playback event stream error: $e');
          },
        );

    _player.processingStateStream.listen((state) async {
      if (state == ProcessingState.completed) {
        final playlistService = getIt<PlaylistService>();
        if (playlistService.autoplayNotifier.value && mediaItem.value != null) {
          final currentTrack = mediaItem.value!.toMusicTrack();
          if (currentTrack.isYouTube) {
            final videoId = _extractVideoId(currentTrack.url);
            debugPrint('🎵 Playback completed. Fetching recommendations for: $videoId');
            
            // Set playback state to loading
            playbackState.add(
              playbackState.value.copyWith(
                processingState: AudioProcessingState.loading,
              ),
            );

            final ytService = getIt<YouTubeService>();
            final recommendations = await ytService.getRecommendations(videoId);
            if (recommendations.isNotEmpty) {
              final nextTrack = recommendations.first;
              debugPrint('🎵 Autoplaying recommended track: "${nextTrack.title}"');
              await addQueueItem(nextTrack.toMediaItem());
              return;
            }
          }
        }
        await stop();
      }
    });
  }

  Future<AudioSource> _createAudioSource(MusicTrack track, MediaItem mediaItemValue) async {
    if (track.isYouTube) {
      final audioQuality = getIt<PlaylistService>().audioQualityNotifier.value;
      debugPrint('🎵 [AudioHandler] Creating source with quality: "$audioQuality" → "${audioQuality.toLowerCase()}"');
      return YouTubeAudioSource(
        videoId: _extractVideoId(track.url),
        quality: audioQuality.toLowerCase(),
        tag: mediaItemValue,
      );
    } else if (track.isAsset) {
      return AudioSource.asset(track.url, tag: mediaItemValue);
    } else if (track.url.startsWith('http')) {
      return AudioSource.uri(Uri.parse(track.url), tag: mediaItemValue);
    } else {
      return AudioSource.uri(Uri.file(track.url), tag: mediaItemValue);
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
      _isResolvingStream = true;
      playbackState.add(
        playbackState.value.copyWith(
          processingState: AudioProcessingState.loading,
        ),
      );

      final mediaItemValue = track.toMediaItem();
      final source = await _createAudioSource(track, mediaItemValue);

      await _playlist.clear();
      final newQueue = [mediaItemValue];
      queue.add(newQueue);
      await _playlist.add(source);

      // Log to local history for recommendations
      try {
        await getIt<PlaylistService>().logPlayedTrack(track);
      } catch (e) {
        debugPrint('⚠️ Failed to log track history: $e');
      }

      _isResolvingStream = false;
      debugPrint('🎵 Starting playback…');
      await play();
      debugPrint('🎵 Playback started ✓');
    } catch (e) {
      _isResolvingStream = false;
      debugPrint('❌ MyAudioHandler.playTrack failed: $e');
      
      // Ignore interruption errors caused by a new track superseding this one
      if (e is PlayerInterruptedException || e.toString().contains('interrupted')) {
        debugPrint('🎵 Playback superseded. Ignoring interruption.');
        return;
      }
      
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

  @override
  Future<void> skipToNext() => _player.seekToNext();

  @override
  Future<void> skipToPrevious() => _player.seekToPrevious();

  @override
  Future<void> addQueueItem(MediaItem mediaItem) async {
    final track = mediaItem.toMusicTrack();
    final source = await _createAudioSource(track, mediaItem);
    await _playlist.add(source);
    final newQueue = List<MediaItem>.from(queue.value)..add(mediaItem);
    queue.add(newQueue);
  }

  @override
  Future<void> insertQueueItem(int index, MediaItem mediaItem) async {
    final track = mediaItem.toMusicTrack();
    final source = await _createAudioSource(track, mediaItem);
    await _playlist.insert(index, source);
    final newQueue = List<MediaItem>.from(queue.value)..insert(index, mediaItem);
    queue.add(newQueue);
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

extension MusicTrackMapper on MusicTrack {
  MediaItem toMediaItem() {
    return MediaItem(
      id: id,
      album: 'Vinandi',
      title: title,
      artist: artist,
      artUri: _safeParseUriGlobal(artUrl),
      extras: {
        'url': url,
        'isAsset': isAsset,
        'isYouTube': isYouTube,
      },
    );
  }
}

Uri? _safeParseUriGlobal(String raw) {
  if (raw.isEmpty) return null;
  try {
    return Uri.parse(raw);
  } catch (_) {
    return null;
  }
}
