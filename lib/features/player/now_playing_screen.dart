import 'package:flutter/material.dart';
import 'lyrics.dart';
import 'dart:io';
import '../../core/services/audio_handler.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_service/audio_service.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/widgets/artwork.dart';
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

  void _showAddToPlaylistBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return GlassContainer(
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
    stream: handler.playbackState.distinct((a, b) =>
        a.shuffleMode == b.shuffleMode && a.repeatMode == b.repeatMode),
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

  @override
  Widget build(BuildContext context) {
    final track = widget.track;
    return Theme(
      data: VinandiTheme.darkTheme,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (track.artUrl.isNotEmpty)
              RepaintBoundary(
                child: Image.network(
                  track.artUrl,
                  cacheWidth: 12,
                  filterQuality: FilterQuality.low,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x990c141c), Color(0xf20c1013), VinandiTheme.darkBg],
                  stops: [0, .68, 1],
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final wide = bounds.maxWidth > 620 && bounds.maxHeight < 560;
                  final size = (wide ? bounds.maxWidth * .38 : bounds.maxWidth - 60)
                      .clamp(96.0, (bounds.maxHeight - (wide ? 96 : 348))
                          .clamp(148.0, 408.0));
                  final cover = Center(
                    child: showLyrics
                        ? SizedBox(
                            height: size,
                            child: Lyrics(track, handler, key: ValueKey(track.id)),
                          )
                        : Artwork(track.artUrl, size: size, radius: 24),
                  );
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: wide ? 880 : 510),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                IconButton(
                                  tooltip: 'Minimize player',
                                  onPressed: () => Navigator.pop(context),
                                  icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
                                ),
                                Expanded(
                                  child: Text(
                                    handler.cast.active ? 'Casting' :
                                        track.isYouTube ? 'YouTube Music' : 'On this device',
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.labelLarge,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Playback options',
                                  onPressed: _options,
                                  icon: const Icon(Icons.more_horiz_rounded),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (wide)
                              Row(
                                children: [
                                  Expanded(child: cover),
                                  const SizedBox(width: 24),
                                  Expanded(child: _controls(context)),
                                ],
                              )
                            else ...[
                              cover,
                              const SizedBox(height: 22),
                              _controls(context),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _controls(BuildContext context) {
    final track = widget.track;
    final theme = Theme.of(context);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white70)),
                ],
              ),
            ),
            ValueListenableBuilder<List<MusicTrack>>(
              valueListenable: _playlistService.favoritesNotifier,
              builder: (_, _, _) {
                final saved = _playlistService.isFavorite(track);
                return IconButton(
                  tooltip: saved ? 'Remove from favorites' : 'Add to favorites',
                  onPressed: () => _playlistService.toggleFavorite(track),
                  icon: Icon(saved ? Icons.favorite_rounded : Icons.favorite_border_rounded),
                  color: saved ? theme.colorScheme.primary : Colors.white,
                );
              },
            ),
          ],
        ),
        _Timeline(key: ValueKey(track.id), stream: widget.positionDataStream, handler: handler),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              _mode(true),
              IconButton(
                tooltip: 'Previous track',
                onPressed: handler.skipToPrevious,
                iconSize: 34,
                icon: const Icon(Icons.skip_previous_rounded),
              ),
              StreamBuilder<PlayerState>(
                stream: handler.states,
                builder: (_, snapshot) {
                  final state = snapshot.data;
                  final busy = state?.processingState == ProcessingState.loading ||
                      state?.processingState == ProcessingState.buffering;
                  final playing = state?.playing ?? handler.isPlaying;
                  return SizedBox.square(
                    dimension: 68,
                    child: IconButton.filled(
                      onPressed: playing ? handler.pause : handler.play,
                      tooltip: playing ? 'Pause' : 'Play',
                      iconSize: 38,
                      icon: busy
                          ? CircularProgressIndicator(color: theme.colorScheme.onPrimary, strokeWidth: 2)
                          : Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'Next track',
                onPressed: handler.skipToNext,
                iconSize: 34,
                icon: const Icon(Icons.skip_next_rounded),
              ),
              _mode(false),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          children: [
            TextButton.icon(
              onPressed: () => setState(() => showLyrics = !showLyrics),
              icon: Icon(showLyrics ? Icons.album_outlined : Icons.lyrics_outlined),
              label: Text(showLyrics ? 'Artwork' : 'Lyrics'),
            ),
            TextButton.icon(
              onPressed: _showQueueBottomSheet,
              icon: const Icon(Icons.queue_music_rounded),
              label: const Text('Queue'),
            ),
          ],
        ),
      ],
    );
  }
}

class _Timeline extends StatefulWidget {
  const _Timeline({super.key, required this.stream, required this.handler});
  final Stream<PositionData> stream;
  final MyAudioHandler handler;

  @override
  State<_Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<_Timeline> {
  double? drag;

  String clock(int ms) {
    final seconds = ms ~/ 1000;
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: StreamBuilder<PositionData>(
      stream: widget.stream,
      builder: (context, snapshot) {
        final total = snapshot.data?.duration.inMilliseconds.toDouble() ?? 0.0;
        final elapsed = drag ?? snapshot.data?.position.inMilliseconds.toDouble() ?? 0.0;
        final current = elapsed.clamp(0.0, total);
        return Column(
          children: [
            Slider(
              padding: const EdgeInsets.symmetric(vertical: 16),
              max: total,
              value: current,
              onChanged: total == 0 ? null : (value) => setState(() => drag = value),
              onChangeEnd: (value) {
                setState(() => drag = null);
                widget.handler.seek(Duration(milliseconds: value.round()));
              },
              semanticFormatterCallback: (value) => clock(value.round()),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(clock(current.round()), style: const TextStyle(color: Colors.white70)),
                Text(clock(total.round()), style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ],
        );
      },
    ),
  );
}
