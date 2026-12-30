import 'package:flutter/material.dart';
import 'lyrics.dart';
import 'dart:io';
import '../../core/services/audio_handler.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_service/audio_service.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/theme/neo_shadow.dart';
import '../../core/models/track.dart';
import '../../core/models/position_data.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/service_locator.dart';
import '../../core/services/playlist_service.dart';

class NowPlayingScreen extends StatefulWidget {
  final AudioPlayer player;
  final MusicTrack track;
  final Stream<PositionData> positionDataStream;

  const NowPlayingScreen({
    super.key,
    required this.player,
    required this.track,
    required this.positionDataStream,
  });

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  final _playlistService = getIt<PlaylistService>();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _showAddToPlaylistBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return GlassContainer(
          blur: 20,
          opacity: Theme.of(context).brightness == Brightness.dark
              ? 0.25
              : 0.15,
          padding: const EdgeInsets.all(24),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
          borderWidth: 1.0,
          borderColor: Theme.of(
            context,
          ).colorScheme.onSurface.withValues(alpha: 0.15),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add to Playlist',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ValueListenableBuilder<Map<String, List<MusicTrack>>>(
                  valueListenable: _playlistService.playlistsNotifier,
                  builder: (context, playlists, child) {
                    final playlistNames = playlists.keys.toList();
                    if (playlistNames.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24.0),
                        child: Center(
                          child: Text(
                            'No custom playlists. Create one in the Library tab first!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ),
                      );
                    }
                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount: playlistNames.length,
                      itemBuilder: (context, index) {
                        final name = playlistNames[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            name,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          leading: Icon(
                            Icons.playlist_add_rounded,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withValues(alpha: 0.7),
                          ),
                          onTap: () async {
                            await _playlistService.addTrackToPlaylist(
                              name,
                              widget.track,
                            );
                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Added to playlist "$name"'),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _cast() async {
    if (handler.cast.active) {
      await handler.returnHere();
      return;
    }
    try {
      final devices = await handler.cast.devices();
      if (!mounted) return;
      if (devices.isEmpty) throw StateError('No devices');
      final device = await showModalBottomSheet<String>(
        context: context,
        builder: (context) => ListView(
          shrinkWrap: true,
          children: [
            for (final entry in devices.entries)
              ListTile(
                leading: const Icon(Icons.cast),
                title: Text(entry.value),
                onTap: () => Navigator.pop(context, entry.key),
              ),
          ],
        ),
      );
      if (device != null && mounted) await handler.sendTo(device);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is StateError && e.message == 'No devices'
                  ? 'No Cast devices found'
                  : 'Receiver could not load this track',
            ),
          ),
        );
      }
    }
  }

  bool showLyrics = false;
  void _options() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            if (Platform.isAndroid)
              ListTile(
                leading: const Icon(Icons.cast),
                title: Text(
                  handler.cast.active
                      ? 'Return playback to phone'
                      : 'Cast this track',
                ),
                subtitle: Text(
                  widget.track.isYouTube
                      ? 'Changing tracks returns playback to this device'
                      : 'Unavailable for local audio',
                ),
                enabled: widget.track.isYouTube,
                onTap: () {
                  Navigator.pop(context);
                  _cast();
                },
              ),
            ListTile(
              leading: const Icon(Icons.lyrics_outlined),
              title: Text(showLyrics ? 'Album artwork' : 'Lyrics'),
              onTap: () {
                setState(() => showLyrics = !showLyrics);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add),
              title: const Text('Add to playlist'),
              onTap: () {
                Navigator.pop(context);
                _showAddToPlaylistBottomSheet();
              },
            ),
            ListTile(
              leading: const Icon(Icons.speed),
              title: const Text('Playback speed'),
              trailing: StreamBuilder<double>(
                stream: widget.player.speedStream,
                builder: (context, s) => DropdownButton<double>(
                  value: s.data ?? widget.player.speed,
                  items: [
                    for (final speed in [.5, .75, 1.0, 1.25, 1.5, 1.75, 2.0])
                      DropdownMenuItem(value: speed, child: Text('$speed×')),
                  ],
                  onChanged: (value) => handler.setSpeed(value!),
                ),
              ),
            ),
            ValueListenableBuilder<String?>(
              valueListenable: handler.sleep,
              builder: (context, value, _) => ListTile(
                leading: const Icon(Icons.bedtime_outlined),
                title: Text(value ?? 'Sleep timer'),
                trailing: PopupMenuButton<int>(
                  onSelected: (v) => handler.setSleep(v < 0 ? null : v),
                  itemBuilder: (_) => [
                    for (final min in [15, 30, 60])
                      PopupMenuItem(value: min, child: Text('$min minutes')),
                    const PopupMenuItem(value: 0, child: Text('End of track')),
                    const PopupMenuItem(value: -1, child: Text('Cancel timer')),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  final handler = getIt<AudioHandler>() as MyAudioHandler;

  Future<void> _saveQueue(List<MediaItem> items) async {
    final form = GlobalKey<FormState>();
    var name = '';
    final save = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Save queue as playlist'),
        content: Form(
          key: form,
          child: TextFormField(
            autofocus: true,
            maxLength: 60,
            decoration: const InputDecoration(labelText: 'Playlist name'),
            onChanged: (text) => name = text.trim(),
            validator: (_) {
              if (name.isEmpty) return 'Enter a name';
              if (_playlistService.playlistsNotifier.value.containsKey(name)) {
                return 'That playlist already exists';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(dialog, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (!mounted || save != true) return;
    var message = 'Saved to $name';
    try {
      await _playlistService.saveQueue(name, items.map((e) => e.toMusicTrack()));
    } catch (_) {
      message = 'Could not save playlist';
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _showQueueBottomSheet() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) => StreamBuilder<List<MediaItem>>(
        stream: handler.queue,
        initialData: handler.queue.value,
        builder: (context, snapshot) {
          final items = snapshot.data!;
          final current = handler.player.currentIndex ?? -1;
          return SafeArea(
            child: Column(
              children: [
                ListTile(
                  leading: IconButton(
                    tooltip: 'Save queue as playlist',
                    onPressed: items.isEmpty ? null : () {
                      Navigator.pop(context);
                      _saveQueue(items);
                    },
                    icon: const Icon(Icons.playlist_add_rounded),
                  ),
                  title: Text('Queue (${items.length})'),
                  trailing: TextButton(
                    onPressed: handler.clearUpcoming,
                    child: const Text('Clear upcoming'),
                  ),
                ),
                Expanded(
                  child: ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    itemCount: items.length,
                    onReorder: (from, to) =>
                        handler.move(from, to > from ? to - 1 : to),
                    itemBuilder: (context, i) {
                      final item = items[i];
                      return ListTile(
                        key: ValueKey(item.extras?['entry']),
                        selected: i == current,
                        leading: i > current
                            ? ReorderableDragStartListener(
                                index: i,
                                child: const Icon(Icons.drag_handle),
                              )
                            : Icon(
                                i == current ? Icons.graphic_eq : Icons.history,
                              ),
                        title: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(item.artist ?? '', maxLines: 1),
                        onTap: () => handler.skipToQueueItem(i),
                        trailing: i == current
                            ? null
                            : IconButton(
                                tooltip: 'Remove',
                                icon: const Icon(Icons.close),
                                onPressed: () => handler.removeQueueItemAt(i),
                              ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _mode(bool shuffle) => StreamBuilder<PlaybackState>(
    stream: handler.playbackState,
    initialData: handler.playbackState.value,
    builder: (context, snapshot) {
      final state = snapshot.data!;
      final active = shuffle
          ? state.shuffleMode != AudioServiceShuffleMode.none
          : state.repeatMode != AudioServiceRepeatMode.none;
      return IconButton(
        tooltip: shuffle ? 'Shuffle' : 'Repeat ${state.repeatMode.name}',
        icon: Icon(
          shuffle
              ? Icons.shuffle
              : state.repeatMode == AudioServiceRepeatMode.one
              ? Icons.repeat_one
              : Icons.repeat,
          color: active ? VinandiTheme.gold : Colors.white60,
        ),
        onPressed: () {
          if (shuffle) {
            handler.setShuffleMode(
              active
                  ? AudioServiceShuffleMode.none
                  : AudioServiceShuffleMode.all,
            );
          } else {
            handler.setRepeatMode(
              !active
                  ? AudioServiceRepeatMode.all
                  : state.repeatMode == AudioServiceRepeatMode.all
                  ? AudioServiceRepeatMode.one
                  : AudioServiceRepeatMode.none,
            );
          }
        },
      );
    },
  );

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: 0.4),
      body: Stack(
        children: [
          // Blurred background image matching the album art
          Positioned.fill(
            child: Image.network(
              widget.track.artUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  Container(color: Colors.transparent),
            ),
          ),
          Positioned.fill(
            child: GlassContainer(
              blur: 50,
              opacity: 0.75,
              borderRadius: BorderRadius.zero,
              child: Container(color: Colors.black12),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 16.0,
              ),
              child: Column(
                children: [
                  // Top Navigation Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: GlassContainer(
                          blur: 15,
                          opacity: 0.2,
                          padding: const EdgeInsets.all(12),
                          borderRadius: BorderRadius.circular(20),
                          child: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                      const Text(
                        'Now Playing',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      GestureDetector(
                        onTap: _options,
                        child: GlassContainer(
                          blur: 15,
                          opacity: 0.2,
                          padding: const EdgeInsets.all(12),
                          borderRadius: BorderRadius.circular(20),
                          child: const Icon(
                            Icons.more_horiz_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const Spacer(),

                  if (showLyrics)
                    Expanded(
                      flex: 10,
                      child: Lyrics(
                        widget.track,
                        handler,
                        key: ValueKey(widget.track.id),
                      ),
                    )
                  else
                    StreamBuilder<PlayerState>(
                      stream: handler.states,
                      builder: (context, snapshot) {
                        final playing = snapshot.data?.playing ?? false;
                        return AnimatedScale(
                          scale: playing ? 1.04 : 0.96,
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutBack,
                          child: Container(
                            width: 290,
                            height: (MediaQuery.sizeOf(context).height - 440)
                                .clamp(100.0, 290.0),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(32),
                              boxShadow: playing
                                  ? NeoShadow.intenseLift
                                  : NeoShadow.softLift,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.12),
                                width: 1.5,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(30),
                              child: Image.network(
                                widget.track.artUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                      color: Colors.grey[900],
                                      child: const Icon(
                                        Icons.music_note,
                                        color: Colors.white54,
                                        size: 64,
                                      ),
                                    ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                  const Spacer(),

                  // Song Metadata
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.track.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.track.artist,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      ValueListenableBuilder<List<MusicTrack>>(
                        valueListenable: _playlistService.favoritesNotifier,
                        builder: (context, favorites, child) {
                          final isFav = _playlistService.isFavorite(
                            widget.track,
                          );
                          return GestureDetector(
                            onTap: () async {
                              await _playlistService.toggleFavorite(
                                widget.track,
                              );
                            },
                            child: Icon(
                              isFav ? Icons.favorite : Icons.favorite_border,
                              color: isFav ? Colors.cyanAccent : Colors.white70,
                              size: 32,
                            ),
                          );
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // Position Progress Slider
                  StreamBuilder<PositionData>(
                    stream: widget.positionDataStream,
                    builder: (context, snapshot) {
                      final positionData = snapshot.data;
                      final position = positionData?.position ?? Duration.zero;
                      final duration = positionData?.duration ?? Duration.zero;

                      return Column(
                        children: [
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 4.0,
                              activeTrackColor: VinandiTheme.gold,
                              inactiveTrackColor: VinandiTheme.gold.withValues(
                                alpha: 0.2,
                              ),
                              thumbColor: VinandiTheme.gold,
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 6.0,
                              ),
                              overlayColor: VinandiTheme.gold.withValues(
                                alpha: 0.15,
                              ),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 16.0,
                              ),
                            ),
                            child: Slider(
                              min: 0.0,
                              max: duration.inMilliseconds.toDouble(),
                              value: position.inMilliseconds.toDouble().clamp(
                                0.0,
                                duration.inMilliseconds.toDouble(),
                              ),
                              onChanged: (value) {
                                handler.seek(
                                  Duration(milliseconds: value.round()),
                                );
                              },
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _formatDuration(position),
                                  style: const TextStyle(
                                    color: Colors.white60,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  _formatDuration(duration),
                                  style: const TextStyle(
                                    color: Colors.white60,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 32),

                  // Player Operations Console
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 10,
                      children: [
                        _mode(true),
                        // Skip Prev Control
                        GestureDetector(
                          onTap: () {
                            getIt<AudioHandler>().skipToPrevious();
                          },
                          child: const Icon(
                            Icons.skip_previous_rounded,
                            color: Colors.white,
                            size: 44,
                          ),
                        ),

                        // Play / Pause Circle
                        StreamBuilder<PlayerState>(
                          stream: handler.states,
                          builder: (context, snapshot) {
                            final playerState = snapshot.data;
                            final processingState =
                                playerState?.processingState;
                            final playing = playerState?.playing;

                            if (processingState == ProcessingState.loading ||
                                processingState == ProcessingState.buffering) {
                              return Container(
                                width: 80.0,
                                height: 80.0,
                                padding: const EdgeInsets.all(16),
                                child: const CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              );
                            } else if (playing != true) {
                              return GestureDetector(
                                onTap: handler.play,
                                child: Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: VinandiTheme.gold,
                                    boxShadow: NeoShadow.softLift,
                                  ),
                                  child: const Icon(
                                    Icons.play_arrow_rounded,
                                    color: VinandiTheme.darkBg,
                                    size: 44,
                                  ),
                                ),
                              );
                            } else if (processingState !=
                                ProcessingState.completed) {
                              return GestureDetector(
                                onTap: handler.pause,
                                child: Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: VinandiTheme.gold,
                                    boxShadow: NeoShadow.softLift,
                                  ),
                                  child: const Icon(
                                    Icons.pause_rounded,
                                    color: VinandiTheme.darkBg,
                                    size: 44,
                                  ),
                                ),
                              );
                            } else {
                              return GestureDetector(
                                onTap: () => handler.seek(Duration.zero),
                                child: Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: VinandiTheme.gold,
                                    boxShadow: NeoShadow.softLift,
                                  ),
                                  child: const Icon(
                                    Icons.replay_rounded,
                                    color: VinandiTheme.darkBg,
                                    size: 44,
                                  ),
                                ),
                              );
                            }
                          },
                        ),

                        // Skip Next Control
                        GestureDetector(
                          onTap: () {
                            getIt<AudioHandler>().skipToNext();
                          },
                          child: const Icon(
                            Icons.skip_next_rounded,
                            color: Colors.white,
                            size: 44,
                          ),
                        ),

                        _mode(false),
                        // Queue Control
                        GestureDetector(
                          onTap: _showQueueBottomSheet,
                          child: const Icon(
                            Icons.queue_music_rounded,
                            color: Colors.white60,
                            size: 26,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
