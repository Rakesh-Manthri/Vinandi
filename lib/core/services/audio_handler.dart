import 'dart:async';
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

  final failure = ValueNotifier<String?>(null);
  final _original = <MediaItem>[];
  bool _shuffled = false;
  int _nextId = 0;
  int _revision = 0;
  int? _logged;
  Future<void> _pending = Future.value();

  Future<void> _edit(Future<void> Function() action) {
    _cancelFade();
    _revision++;
    return _pending = _pending.then((_) async {
      failure.value = null;
      try {
        await action();
      } catch (error) {
        _failed(error);
      } finally {
        _isResolvingStream = false;
        _sync();
      }
    });
  }

  void _failed(Object error) {
    debugPrint('Playback: $error');
    failure.value = 'Could not play this track';
  }

  MediaItem _entry(MediaItem item) =>
      item.copyWith(extras: {...?item.extras, 'entry': ++_nextId});

  List<MediaItem> get _items =>
      _player.sequence.map((s) => s.tag as MediaItem).toList();

  void _sync() {
    final items = _items;
    queue.add(items);
    final index = _player.currentIndex;
    final item = index != null && index < items.length ? items[index] : null;
    mediaItem.add(item);
    playbackState.add(_transformEvent(_player.playbackEvent));
    final id = item?.extras?['entry'] as int?;
    if (item != null &&
        _player.playing &&
        _player.processingState == ProcessingState.ready &&
        id != _logged) {
      _logged = id;
      unawaited(
        getIt<PlaylistService>()
            .logPlayedTrack(item.toMusicTrack())
            .catchError((Object e) => debugPrint('$e')),
      );
    }
  }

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

    _player.positionStream.listen(_tick);
    _player.sequenceStateStream.listen((_) => _sync());
    _player.positionDiscontinuityStream.listen((event) {
      if (event.reason == PositionDiscontinuityReason.autoAdvance &&
          event.previousEvent.currentIndex == event.event.currentIndex) {
        _logged = null;
        _sync();
      }
    });
    _player.playerStateStream.listen((_) => _sync());
    _player.playbackEventStream
        .map(_transformEvent)
        .listen(playbackState.add, onError: _failed);
    _player.errorStream.listen(_failed);
    _player.processingStateStream.distinct().listen((state) {
      if (state == ProcessingState.completed) unawaited(_complete());
    });
  }

  final sleep = ValueNotifier<String?>(null);
  Timer? _timer;
  void setSleep(int? minutes) {
    _timer?.cancel();
    sleep.value = null;
    if (minutes == null) return;
    _cancelFade();
    if (minutes == 0) {
      sleep.value = 'End of track';
      return;
    }
    final until = DateTime.now().add(Duration(minutes: minutes));
    sleep.value = '$minutes min';
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = until.difference(DateTime.now());
      if (left <= Duration.zero) {
        setSleep(null);
        pause();
      } else {
        sleep.value =
            '${left.inMinutes}:${(left.inSeconds % 60).toString().padLeft(2, "0")}';
      }
    });
  }

  @override
  Future<void> setSpeed(double speed) {
    _cancelFade();
    return _player.setSpeed(speed.clamp(0.5, 2));
  }

  AudioPlayer? _overlap;
  int? _attempted;
  void _cancelFade() {
    final other = _overlap;
    if (other == null) return;
    _overlap = null;
    unawaited(other.dispose());
    unawaited(_player.setVolume(1));
  }

  void _tick(Duration position) {
    final duration = _player.duration;
    if (!_player.playing ||
        duration == null ||
        _player.processingState != ProcessingState.ready)
      return;
    final remaining = duration - position;
    if (sleep.value == 'End of track') {
      if (remaining.inMilliseconds <= 200 * _player.speed) {
        setSleep(null);
        pause();
      }
      return;
    }
    if (remaining.inMilliseconds > 5500) {
      _attempted = null;
      return;
    }
    final index = _player.currentIndex;
    if (index == null ||
        _player.speed != 1 ||
        _player.loopMode == LoopMode.one ||
        _overlap != null ||
        _attempted == index ||
        duration.inSeconds < 7 ||
        index + 1 >= queue.value.length ||
        !getIt<PlaylistService>().crossfade.value)
      return;
    final current = queue.value[index].toMusicTrack();
    final next = queue.value[index + 1].toMusicTrack();
    if (!current.url.startsWith('/') || !next.url.startsWith('/')) return;
    _attempted = index;
    unawaited(_fade(index, next.url, duration));
  }

  // Preload the next file and mirror Android effects on the overlap player.
  Future<void> _fade(int index, String path, Duration duration) async {
    final eq = AndroidEqualizer();
    final loud = AndroidLoudnessEnhancer();
    final other = AudioPlayer(
      handleInterruptions: false,
      handleAudioSessionActivation: false,
      audioPipeline: AudioPipeline(
        androidAudioEffects: Platform.isAndroid ? [eq, loud] : [],
      ),
    );
    _overlap = other;
    try {
      await other.setVolume(0);
      final length = await other.setFilePath(path);
      if (length == null || length.inSeconds < 6) return;
      if (Platform.isAndroid) {
        final prefs = getIt<PlaylistService>();
        if (prefs.equalizerEnabledNotifier.value) {
          await eq.setEnabled(true);
          final bands = (await eq.parameters).bands;
          final gains = prefs.equalizerBandsNotifier.value;
          if (bands.length != gains.length) return;
          for (final band in bands) {
            await band.setGain(gains[band.index]);
          }
        }
        if (prefs.loudnessEnabledNotifier.value) {
          await loud.setTargetGain(prefs.loudnessGainNotifier.value);
          await loud.setEnabled(true);
        }
      }
      bool started = false;
      while (_overlap == other &&
          _player.currentIndex == index &&
          _player.playing &&
          _player.processingState == ProcessingState.ready) {
        final left = (duration - _player.position).inMilliseconds;
        if (left <= 3000) {
          if (!started) {
            if (left < 2500) return;
            started = true;
            unawaited(
              other.play().catchError((Object e) {
                if (_overlap == other) _cancelFade();
              }),
            );
          }
          final ratio = (left / 3000).clamp(0.0, 1.0);
          await other.setVolume(1 - ratio);
          if (_overlap != other) return;
          await _player.setVolume(ratio);
          if (left <= 100) {
            await _player.seek(other.position, index: index + 1);
            break;
          }
        }
        await Future<void>.delayed(const Duration(milliseconds: 35));
      }
    } catch (e) {
      debugPrint('Crossfade unavailable: $e');
    } finally {
      if (other == _overlap) _cancelFade();
    }
  }

  bool _radio = false;
  Future<void> startRadio(MusicTrack seed) async {
    final revision = ++_revision;
    final tracks = await getIt<YouTubeService>().getRecommendations(seed.id);
    if (revision != _revision) return;
    await playTracks([
      seed,
      ...tracks.where((t) => t.id != seed.id),
    ], radio: true);
  }

  Future<void> _complete() async {
    if (sleep.value == 'End of track') {
      setSleep(null);
      await pause();
      return;
    }
    final revision = _revision;
    final track = mediaItem.value?.toMusicTrack();
    if (_player.loopMode != LoopMode.off || track == null) return;
    await _player.pause();
    if (!track.isYouTube ||
        (!_radio && !getIt<PlaylistService>().autoplayNotifier.value))
      return;
    try {
      final songs = await getIt<YouTubeService>().getRecommendations(
        _extractVideoId(track.url),
      );
      if (revision != _revision ||
          songs.isEmpty ||
          (!_radio && !getIt<PlaylistService>().autoplayNotifier.value))
        return;
      await _edit(() async {
        final start = _items.length;
        final seen = _items.map((e) => e.id).toSet();
        for (final song
            in songs.where((t) => seen.add(t.id)).take(_radio ? 10 : 1)) {
          await _append(song.toMediaItem(), _items.length);
        }
        if (_items.length == start) return;
        await _player.seek(Duration.zero, index: start);
        _start();
      });
    } catch (e) {
      _failed(e);
    }
  }

  Future<AudioSource> _createAudioSource(
    MusicTrack track,
    MediaItem mediaItemValue,
  ) async {
    if (track.isYouTube) {
      final audioQuality = getIt<PlaylistService>().audioQualityNotifier.value;
      debugPrint(
        '🎵 [AudioHandler] Creating source with quality: "$audioQuality" → "${audioQuality.toLowerCase()}"',
      );
      return YouTubeAudioSource(
        videoId: _extractVideoId(track.url),
        quality: audioQuality.toLowerCase(),
        tag: mediaItemValue,
      );
    } else if (track.isAsset) {
      return AudioSource.asset(track.url, tag: mediaItemValue);
    } else if (track.url.startsWith('http') ||
        track.url.startsWith('content:')) {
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

  void _start() {
    unawaited(_player.play().catchError(_failed));
  }

  Future<void> playTrack(MusicTrack track) => playTracks([track]);

  Future<void> playTracks(
    List<MusicTrack> tracks, {
    int start = 0,
    bool shuffle = false,
    bool radio = false,
  }) {
    final entries = tracks.map((track) => _entry(track.toMediaItem())).toList();
    return _edit(() async {
      if (entries.isEmpty) return;
      _isResolvingStream = true;
      _original
        ..clear()
        ..addAll(entries);
      _radio = radio;
      _shuffled = shuffle;
      if (shuffle) entries.shuffle();
      await _player.pause();
      final sources = await Future.wait(
        entries.map((e) => _createAudioSource(e.toMusicTrack(), e)),
      );
      await _player.setAudioSources(sources, initialIndex: start);
      _isResolvingStream = false;
      _start();
    });
  }

  @override
  Future<void> play() => _edit(() async {
    if (_player.processingState == ProcessingState.completed) {
      _logged = null;
      await _player.seek(Duration.zero);
    }
    _start();
  });
  @override
  Future<void> pause() {
    _cancelFade();
    _revision++;
    return _player.pause();
  }

  @override
  Future<void> stop() {
    _cancelFade();
    _revision++;
    return _player.stop();
  }

  @override
  Future<void> seek(Duration position) {
    _cancelFade();
    _revision++;
    return _player.seek(position);
  }

  @override
  Future<void> skipToNext() => _edit(_player.seekToNext);
  @override
  Future<void> skipToPrevious() => _edit(_player.seekToPrevious);
  @override
  Future<void> skipToQueueItem(int index) => _edit(() async {
    if (index < 0 || index >= _items.length) return;
    await _player.seek(Duration.zero, index: index);
    _start();
  });

  Future<void> retry() => _edit(() async {
    await _player.load();
    _start();
  });

  Future<void> _append(MediaItem item, int index) async {
    final e = _entry(item);
    final source = await _createAudioSource(e.toMusicTrack(), e);
    final before = _items;
    index = index.clamp(0, before.length);
    if (before.isEmpty) {
      await _player.setAudioSources([source]);
    } else {
      await _player.insertAudioSource(index, source);
    }
    _original.insert(
      index == before.length
          ? _original.length
          : _original.indexWhere((x) => identical(x, before[index])),
      e,
    );
  }

  @override
  Future<void> addQueueItem(MediaItem mediaItem) =>
      _edit(() => _append(mediaItem, _items.length));
  @override
  Future<void> insertQueueItem(int index, MediaItem mediaItem) =>
      _edit(() => _append(mediaItem, index));
  Future<void> playNext(MediaItem item) =>
      _edit(() => _append(item, (_player.currentIndex ?? -1) + 1));

  @override
  Future<void> removeQueueItemAt(int index) => _edit(() async {
    if (index == _player.currentIndex || index < 0 || index >= _items.length)
      return;
    final item = _items[index];
    await _player.removeAudioSourceAt(index);
    _original.removeWhere((e) => identical(e, item));
  });

  Future<void> clearUpcoming() => _edit(() async {
    final start = (_player.currentIndex ?? -1) + 1;
    final removed = _items.skip(start).toList();
    if (removed.isEmpty) return;
    await _player.removeAudioSourceRange(start, _items.length);
    _original.removeWhere((e) => removed.any((r) => identical(e, r)));
  });

  Future<void> move(int from, int to) => _edit(() async {
    final current = _player.currentIndex ?? -1;
    if (from <= current || to <= current || from == to) return;
    await _player.moveAudioSource(from, to);
    if (!_shuffled)
      _original
        ..clear()
        ..addAll(_items);
  });

  // Keep the native playlist in audible order so explicit Play Next and
  // manual moves cannot be randomized by a second native shuffle order.
  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode mode) => _edit(() async {
    final enabled = mode != AudioServiceShuffleMode.none;
    if (enabled == _shuffled) return;
    final ordered = _items;
    final current = _player.currentIndex ?? -1;
    final upcoming = ordered.skip(current + 1).toList();
    if (enabled) {
      upcoming.shuffle();
    } else {
      int rank(MediaItem e) => _original.indexWhere((i) => identical(i, e));
      upcoming.sort((a, b) => rank(a).compareTo(rank(b)));
    }
    for (var i = 0; i < upcoming.length; i++) {
      final target = current + 1 + i;
      final from = ordered.indexWhere((e) => identical(e, upcoming[i]));
      if (from != target) {
        await _player.moveAudioSource(from, target);
        ordered.insert(target, ordered.removeAt(from));
      }
    }
    _shuffled = enabled;
  });

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode mode) => _edit(
    () => _player.setLoopMode(
      mode == AudioServiceRepeatMode.one
          ? LoopMode.one
          : mode == AudioServiceRepeatMode.all
          ? LoopMode.all
          : LoopMode.off,
    ),
  );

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
      shuffleMode: _shuffled
          ? AudioServiceShuffleMode.all
          : AudioServiceShuffleMode.none,
      repeatMode: switch (_player.loopMode) {
        LoopMode.off => AudioServiceRepeatMode.none,
        LoopMode.one => AudioServiceRepeatMode.one,
        LoopMode.all => AudioServiceRepeatMode.all,
      },
      queueIndex: event.currentIndex,
    );
  }

  Future<void> initAudioEffects() async {
    await _loadLoudnessEnhancer();
    await _loadEqualizer();
  }

  Future<void> _loadLoudnessEnhancer() async {
    try {
      final playlistService = getIt<PlaylistService>();
      await _loudnessEnhancer.setEnabled(
        playlistService.loudnessEnabledNotifier.value,
      );
      await _loudnessEnhancer.setTargetGain(
        playlistService.loudnessGainNotifier.value,
      );
    } catch (e) {
      debugPrint('Error loading loudness enhancer: $e');
    }
  }

  Future<void> _loadEqualizer() async {
    if (!Platform.isAndroid || _equalizer == null) return;
    try {
      final playlistService = getIt<PlaylistService>();
      await _equalizer!.setEnabled(
        playlistService.equalizerEnabledNotifier.value,
      );
      _equalizerParams = await _equalizer!.parameters;
      final storedBands = playlistService.equalizerBandsNotifier.value;
      if (storedBands.isEmpty) {
        final initialBands = _equalizerParams!.bands
            .map((b) => b.gain)
            .toList();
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
    final newBandsGains = List<double>.from(
      getIt<PlaylistService>().equalizerBandsNotifier.value,
    );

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
    return MusicTrack.fromJson({
      ...?extras,
      'id': id,
      'title': title,
      'artist': artist,
      'artUrl': artUri?.toString() ?? '',
      'durationMs': duration?.inMilliseconds ?? extras?['durationMs'],
    });
  }
}

extension MusicTrackMapper on MusicTrack {
  MediaItem toMediaItem() {
    return MediaItem(
      id: id,
      album: album,
      duration: durationMs == null ? null : Duration(milliseconds: durationMs!),
      title: title,
      artist: artist,
      artUri: _safeParseUriGlobal(artUrl),
      extras: toJson()..removeWhere((key, value) => value == null),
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
