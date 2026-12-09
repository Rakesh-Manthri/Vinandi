import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../models/track.dart';
import 'yt_audio_source.dart';
import '../di/service_locator.dart';
import 'playlist_service.dart';
import 'youtube_service.dart';

class MyAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  final AndroidLoudnessEnhancer _loudnessEnhancer = AndroidLoudnessEnhancer();
  AndroidEqualizer? _equalizer;
  AndroidEqualizerParameters? _equalizerParams;
  late final AudioPlayer _player;

  bool _isResolvingStream = false;

  AudioPlayer get player => _player;

  // ignore: deprecated_member_use
  final _playlist = ConcatenatingAudioSource(children: []);

  MyAudioHandler() {
    if (Platform.isAndroid) {
      _equalizer = AndroidEqualizer();
    }
    final AudioPipeline pipeline = AudioPipeline(
      androidAudioEffects: [
        if (Platform.isAndroid && _equalizer != null) _equalizer!,
        _loudnessEnhancer,
      ],
    );
    _player = AudioPlayer(
      audioPipeline: pipeline,
      userAgent:
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
    );

    _player.setAudioSource(_playlist);
    _initAudioEffects();
    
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

  Future<void> _initAudioEffects() async {
    await _loadLoudnessEnhancer();
    await _loadEqualizer();
  }

  Future<void> _loadLoudnessEnhancer() async {
    try {
      final playlistService = getIt<PlaylistService>();
      await _loudnessEnhancer.setEnabled(playlistService.loudnessEnabledNotifier.value);
      await _loudnessEnhancer.setTargetGain(playlistService.loudnessGainNotifier.value);
    } catch (e) {
      debugPrint('Error loading loudness enhancer: $e');
    }
  }

  Future<void> _loadEqualizer() async {
    if (!Platform.isAndroid || _equalizer == null) return;
    try {
      final playlistService = getIt<PlaylistService>();
      await _equalizer!.setEnabled(playlistService.equalizerEnabledNotifier.value);
      _equalizerParams = await _equalizer!.parameters;
      final storedBands = playlistService.equalizerBandsNotifier.value;
      if (storedBands.isEmpty) {
        final initialBands = _equalizerParams!.bands.map((b) => b.gain).toList();
        await playlistService.setEqualizerBands(initialBands);
      } else {
        for (var band in _equalizerParams!.bands) {
          if (band.index < storedBands.length) {
            await band.setGain(storedBands[band.index]);
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading equalizer: $e');
    }
  }

  Future<void> setLoudnessEnabled(bool enabled) async {
    await _loudnessEnhancer.setEnabled(enabled);
    await getIt<PlaylistService>().setLoudnessEnabled(enabled);
  }

  Future<void> setLoudnessGain(double gain) async {
    await _loudnessEnhancer.setTargetGain(gain);
    await getIt<PlaylistService>().setLoudnessGain(gain);
  }

  Future<void> setEqualizerEnabled(bool enabled) async {
    await _equalizer?.setEnabled(enabled);
    await getIt<PlaylistService>().setEqualizerEnabled(enabled);
  }

  Future<void> setEqualizerBandGain(int bandIndex, double gain) async {
    await getIt<PlaylistService>().setEqualizerBandGain(bandIndex, gain);
    if (_equalizer != null) {
      _equalizerParams = await _equalizer!.parameters;
      if (bandIndex < _equalizerParams!.bands.length) {
        await _equalizerParams!.bands[bandIndex].setGain(gain);
      }
    }
  }

  Future<Map<String, dynamic>?> getEqualizerParameters() async {
    if (!Platform.isAndroid || _equalizer == null) return null;
    _equalizerParams = await _equalizer!.parameters;
    return _equalizerParams!.toMap();
  }

  Future<void> setEqualizerPreset(String presetName) async {
    await getIt<PlaylistService>().setEqualizerPreset(presetName);
    if (presetName == 'Custom' || _equalizer == null) return;

    final presetGains = equalizerPresets[presetName];
    if (presetGains == null) return;

    _equalizerParams = await _equalizer!.parameters;
    final newBandsGains = List<double>.from(getIt<PlaylistService>().equalizerBandsNotifier.value);

    for (var band in _equalizerParams!.bands) {
      final freq = band.centerFrequency;
      final presetIdx = _getPresetIndexForFrequency(freq);
      final gain = presetGains[presetIdx];

      await band.setGain(gain);

      while (newBandsGains.length <= band.index) {
        newBandsGains.add(0.0);
      }
      newBandsGains[band.index] = gain;
    }

    await getIt<PlaylistService>().setEqualizerBands(newBandsGains);
  }

  static int _getPresetIndexForFrequency(double frequency) {
    if (frequency <= 150) return 0;
    if (frequency <= 500) return 1;
    if (frequency <= 2000) return 2;
    if (frequency <= 8000) return 3;
    return 4;
  }

  static const Map<String, List<double>> equalizerPresets = {
    'Regular': [3.0, 1.0, 0.0, 1.5, 2.5],
    'Classical': [5.0, 3.0, -2.0, 4.0, 4.0],
    'Dance': [6.0, 0.0, 2.0, 4.0, 1.0],
    'Flat': [0.0, 0.0, 0.0, 0.0, 0.0],
    'Folk': [3.0, 0.0, 0.0, 2.0, -1.0],
    'Heavy Metal': [4.0, 1.0, 9.0, 3.0, 0.0],
    'Hip-Hop': [5.0, 3.0, 0.0, 1.0, 3.0],
    'Jazz': [4.0, 2.0, -2.0, 2.0, 5.0],
    'Pop': [-1.0, 2.0, 5.0, 1.0, -2.0],
    'Rock': [5.0, 3.0, -1.0, 3.0, 5.0],
  };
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

extension on AndroidEqualizerParameters {
  Map<String, dynamic> toMap() {
    return {
      'maxDecibels': maxDecibels,
      'minDecibels': minDecibels,
      'bands': bands
          .map(
            (e) => {
              'centerFrequency': e.centerFrequency,
              'gain': e.gain,
              'index': e.index,
            },
          )
          .toList(),
    };
  }
}
