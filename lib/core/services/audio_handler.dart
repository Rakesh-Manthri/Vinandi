import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import '../models/track.dart';

class MyAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  final _player = AudioPlayer();

  AudioPlayer get player => _player;

  MyAudioHandler() {
    // Pipe player state events directly into the audio service
    _player.playbackEventStream.map(_transformEvent).pipe(playbackState);

    // Watch for processing state changes to handle track completions
    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        stop();
      }
    });
  }

  // Load and play a specific track
  Future<void> playTrack(MusicTrack track) async {
    try {
      final mediaItemValue = MediaItem(
        id: track.id,
        album: 'Vinandi Playback',
        title: track.title,
        artist: track.artist,
        artUri: Uri.parse(track.artUrl),
        extras: {
          'url': track.url,
          'isAsset': track.isAsset,
        },
      );

      mediaItem.add(mediaItemValue);

      AudioSource source;
      if (track.isAsset) {
        source = AudioSource.uri(
          Uri.parse(track.url),
          tag: mediaItemValue,
        );
      } else if (track.url.startsWith('http')) {
        source = AudioSource.uri(
          Uri.parse(track.url),
          tag: mediaItemValue,
        );
      } else {
        // Local File Path
        source = AudioSource.uri(
          Uri.file(track.url),
          tag: mediaItemValue,
        );
      }

      await _player.setAudioSource(source);
      await play();
    } catch (e) {
      // Log or handle setup errors
      playbackState.add(playbackState.value.copyWith(
        errorMessage: e.toString(),
      ));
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
    await _player.stop();
    await playbackState.firstWhere((state) => state.processingState == AudioProcessingState.idle);
  }

  /// Helper to convert just_audio playback event to audio_service's PlaybackState
  PlaybackState _transformEvent(PlaybackEvent event) {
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
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_player.processingState] ?? AudioProcessingState.idle,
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
      artUrl: artUri?.toString() ?? 'https://picsum.photos/300/300',
      isAsset: extras?['isAsset'] as bool? ?? false,
    );
  }
}
