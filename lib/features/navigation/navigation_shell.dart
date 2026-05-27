import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_service/audio_service.dart';
import 'package:rxdart/rxdart.dart';
import 'package:file_picker/file_picker.dart';

import '../../core/widgets/mesh_background.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/theme/neo_shadow.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/service_locator.dart';
import '../../core/services/audio_handler.dart';
import '../../core/models/track.dart';
import '../../core/models/position_data.dart';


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
  MusicTrack? _currentTrack;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // Listen to background service track updates to sync UI metadata
    _audioHandler.mediaItem.listen((item) {
      if (mounted) {
        setState(() {
          _currentTrack = item?.toMusicTrack();
        });
      }
    });
    _initAudio();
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
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        final filePath = result.files.single.path!;
        final fileName = result.files.single.name;
        final trackName = fileName.split('.').first;

        final newTrack = MusicTrack(
          id: filePath,
          title: trackName,
          artist: 'Local Track',
          url: filePath,
          artUrl: 'https://picsum.photos/300/300?random=99',
          isAsset: false,
        );

        await _audioHandler.playTrack(newTrack);
      }
    } catch (e) {
      debugPrint("Error picking local audio: $e");
    }
  }

  Stream<PositionData> get _positionDataStream =>
      Rx.combineLatest3<Duration, Duration, Duration?, PositionData>(
          _audioHandler.player.positionStream,
          _audioHandler.player.bufferedPositionStream,
          _audioHandler.player.durationStream,
          (position, bufferedPosition, duration) => PositionData(
              position, bufferedPosition, duration ?? Duration.zero));

  @override
  void dispose() {
    super.dispose();
  }

  void _showNowPlayingScreen() {
    if (_currentTrack == null) return;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return SizedBox(
          height: MediaQuery.of(context).size.height,
          child: NowPlayingScreen(
            player: _audioHandler.player,
            track: _currentTrack!,
            positionDataStream: _positionDataStream,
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
    return Scaffold(
      body: MeshBackground(
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              // Main Tab View Stack
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 120.0), // Padding to clear miniplayer + bottom bar
                  child: IndexedStack(
                    index: _currentIndex,
                    children: [
                      HomeTab(
                        onPickLocalAudio: _pickLocalAudio,
                        onPlayTrack: _playTrack,
                        currentTrack: _currentTrack,
                        onNavigateToSearch: () => setState(() => _currentIndex = 1),
                        onNavigateToPlaylists: () => setState(() => _currentIndex = 2),
                        onNavigateToFavorites: _navigateToFavorites,
                      ),
                      SearchTab(
                        onPlayTrack: _playTrack,
                        currentTrack: _currentTrack,
                      ),
                      const PlaylistsTab(),
                      const SettingsTab(),
                    ],
                  ),
                ),
              ),
              
              // Bottom Floating Players & Controllers Layout
              Align(
                alignment: Alignment.bottomCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Persistent Mini Player Card
                    if (_currentTrack != null)
                      StreamBuilder<SequenceState?>(
                        stream: _audioHandler.player.sequenceStateStream,
                        builder: (context, snapshot) {
                          return MiniPlayer(
                            player: _audioHandler.player,
                            track: _currentTrack!,
                            positionDataStream: _positionDataStream,
                            onTap: _showNowPlayingScreen,
                          );
                        },
                      ),
                    
                    const SizedBox(height: 10),
                    // Bottom Navigation Bar
                    _buildBottomNavBar(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: GlassContainer(
        blur: 20,
        opacity: 0.15,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        borderRadius: BorderRadius.circular(24),
        shadows: NeoShadow.softLift,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(0, Icons.home_rounded, 'Home'),
            _buildNavItem(1, Icons.search_rounded, 'Search'),
            _buildNavItem(2, Icons.library_music_rounded, 'Library'),
            _buildNavItem(3, Icons.settings_rounded, 'Settings'),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _currentIndex = index;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? VinandiTheme.gold.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? VinandiTheme.gold : Colors.white54,
              size: 22,
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: VinandiTheme.gold,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
