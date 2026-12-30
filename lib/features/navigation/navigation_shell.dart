import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:rxdart/rxdart.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/services/backup.dart';

import '../../core/widgets/mesh_background.dart';
import '../../core/di/service_locator.dart';
import '../../core/services/audio_handler.dart';
import '../../core/models/track.dart';
import '../../core/models/position_data.dart';
import '../../core/services/playlist_service.dart';

import '../home/home_tab.dart';
import '../search/search_tab.dart';
import '../playlists/playlists_tab.dart';
import '../playlists/playlist_detail_screen.dart';
import '../settings/settings_tab.dart';
import '../player/now_playing_screen.dart';
import '../player/widgets/mini_player.dart';

class NavigationShell extends StatefulWidget {
  const NavigationShell({super.key});

  @override
  State<NavigationShell> createState() => _NavigationShellState();
}

class _NavigationShellState extends State<NavigationShell> {
  final _audioHandler = getIt<AudioHandler>() as MyAudioHandler;
  late final StreamSubscription<MediaItem?> _mediaUpdates;
  MusicTrack? _currentTrack;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // Listen to background service track updates to sync UI metadata
    _mediaUpdates = _audioHandler.mediaItem
        .distinct((a, b) => identical(a, b))
        .listen((item) {
          if (mounted) {
            setState(() {
              _currentTrack = item?.toMusicTrack();
            });
          }
        });
    _audioHandler.failure.addListener(_showFailure);
    _initAudio();
  }

  void _showFailure() {
    if (!mounted || _audioHandler.failure.value == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Expanded(child: Text(_audioHandler.failure.value!)),
            TextButton(
              onPressed: _audioHandler.retry,
              child: const Text('Retry'),
            ),
            TextButton(
              onPressed: _audioHandler.skipToNext,
              child: const Text('Skip'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _initAudio() async {
    try {
      if (_audioHandler.mediaItem.value != null) {
        _currentTrack = _audioHandler.mediaItem.value!.toMusicTrack();
      }
    } catch (e) {
      debugPrint("Error initializing audio: $e");
    }
  }

  Future<void> _playTrack(MusicTrack track) async {
    try {
      await _audioHandler.playTrack(track);
    } catch (e) {
      debugPrint("Error playing track: $e");
    }
  }

  Future<void> _pickLocalAudio() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.audio,
        allowMultiple: true,
      );

      if (result != null && result.files.isNotEmpty) {
        final playlistService = getIt<PlaylistService>();
        const playlistName = 'Local Imports';
        await playlistService.createPlaylist(playlistName);

        final List<MusicTrack> importedTracks = [];
        for (final file in result.files) {
          if (file.path != null) {
            final filePath = await LibraryBackup.pickAudio(file.path!);
            final fileName = file.name;
            final trackName = fileName.replaceFirst(RegExp(r'\.[^./]+$'), '');

            final track = MusicTrack(
              id: filePath,
              title: trackName,
              artist: 'Local Track',
              folder: 'Imports',
              url: filePath,
              artUrl: '',
              isAsset: false,
            );

            await playlistService.addTrackToPlaylist(playlistName, track);
            importedTracks.add(track);
          }
        }

        if (importedTracks.isNotEmpty) {
          await _audioHandler.playTracks(importedTracks);
        }
      }
    } catch (e) {
      debugPrint("Error picking local audio: $e");
    }
  }

  Stream<PositionData> get _positionDataStream =>
      Rx.combineLatest3<Duration, Duration, Duration?, PositionData>(
        _audioHandler.positions,
        _audioHandler.player.bufferedPositionStream,
        _audioHandler.player.durationStream,
        (position, bufferedPosition, duration) =>
            PositionData(position, bufferedPosition, duration ?? Duration.zero),
      );

  @override
  void dispose() {
    _mediaUpdates.cancel();
    _audioHandler.failure.removeListener(_showFailure);
    super.dispose();
  }

  void _showNowPlayingScreen() {
    final current = _currentTrack;
    if (current == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return SizedBox(
          height: MediaQuery.of(context).size.height,
          child: StreamBuilder<MediaItem?>(
            stream: _audioHandler.mediaItem,
            builder: (context, item) => NowPlayingScreen(
              player: _audioHandler.player,
              track: item.data?.toMusicTrack() ?? current,
              positionDataStream: _positionDataStream,
            ),
          ),
        );
      },
    );
  }

  void _navigateToFavorites() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const PlaylistDetailScreen(
          playlistName: 'Favorites',
          isFavorites: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final destinations = <Widget>[
      HomeTab(
        onPickLocalAudio: _pickLocalAudio,
        onPlayTrack: _playTrack,
        currentTrack: _currentTrack,
        onNavigateToSearch: () => _select(1),
        onNavigateToPlaylists: () => _select(2),
        onNavigateToFavorites: _navigateToFavorites,
      ),
      SearchTab(onPlayTrack: _playTrack, currentTrack: _currentTrack),
      const PlaylistsTab(),
      const SettingsTab(),
    ];
    return Scaffold(
      body: MeshBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _currentIndex,
            children: [
              for (final (index, tab) in destinations.indexed)
                TickerMode(
                  enabled: _currentIndex == index,
                  child: _visited.contains(index) ? tab : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: keyboard ? null : Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_currentTrack != null)
            MiniPlayer(
              track: _currentTrack!,
              positionDataStream: _positionDataStream,
              onTap: _showNowPlayingScreen,
            ),
          NavigationBar(
            height: 68,
            selectedIndex: _currentIndex,
            onDestinationSelected: _select,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.search_rounded), label: 'Search'),
              NavigationDestination(icon: Icon(Icons.library_music_outlined),
                  selectedIcon: Icon(Icons.library_music_rounded), label: 'Library'),
              NavigationDestination(icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings_rounded), label: 'Settings'),
            ],
          ),
        ],
      ),
    );
  }

  final _visited = <int>{0};

  void _select(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (index == _currentIndex) return;
    setState(() {
      _visited.add(index);
      _currentIndex = index;
    });
  }
}
