import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/widgets/mesh_background.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/service_locator.dart';
import '../../core/services/playlist_service.dart';
import '../../core/services/audio_handler.dart';
import '../../core/models/track.dart';

class PlaylistDetailScreen extends StatelessWidget {
  final String playlistName;
  final bool isFavorites;
  final bool isHistory;

  const PlaylistDetailScreen({
    super.key,
    required this.playlistName,
    this.isFavorites = false,
    this.isHistory = false,
  });

  Future<void> _playTrack(BuildContext context, MusicTrack track) async {
    try {
      final audioHandler = getIt<AudioHandler>() as MyAudioHandler;
      await audioHandler.playTrack(track);
    } catch (e) {
      debugPrint('Error playing track from playlist: $e');
    }
  }

  void _confirmDeletePlaylist(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.transparent,
          contentPadding: EdgeInsets.zero,
          content: GlassContainer(
            blur: 20,
            opacity: Theme.of(context).brightness == Brightness.dark
                ? 0.1
                : 0.5,
            padding: const EdgeInsets.all(24),
            borderRadius: BorderRadius.circular(28),
            borderWidth: 1.0,
            borderColor: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.15),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Delete Playlist',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Are you sure you want to delete "$playlistName"? This action cannot be undone.',
                  style: TextStyle(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.7),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.withValues(alpha: 0.2),
                        foregroundColor: Colors.redAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        final playlistService = getIt<PlaylistService>();
                        Navigator.pop(context); // Close dialog first!
                        await playlistService.deletePlaylist(playlistName);
                        if (context.mounted) {
                          Navigator.pop(context); // Close details screen
                        }
                      },
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmClearHistory(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.transparent,
          contentPadding: EdgeInsets.zero,
          content: GlassContainer(
            blur: 20,
            opacity: Theme.of(context).brightness == Brightness.dark
                ? 0.1
                : 0.5,
            padding: const EdgeInsets.all(24),
            borderRadius: BorderRadius.circular(28),
            borderWidth: 1.0,
            borderColor: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.15),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Clear History',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Are you sure you want to clear your listening history? This action cannot be undone.',
                  style: TextStyle(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.7),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.withValues(alpha: 0.2),
                        foregroundColor: Colors.redAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        final playlistService = getIt<PlaylistService>();
                        Navigator.pop(context); // Close dialog
                        await playlistService.clearHistory();
                      },
                      child: const Text('Clear'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final playlistService = getIt<PlaylistService>();

    return Scaffold(
      body: MeshBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Custom Navigation Bar
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 16.0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: GlassContainer(
                        blur: 15,
                        opacity: 0.2,
                        padding: const EdgeInsets.all(12),
                        borderRadius: BorderRadius.circular(20),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Theme.of(context).colorScheme.onSurface,
                          size: 20,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        playlistName,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isHistory)
                      GestureDetector(
                        onTap: () => _confirmClearHistory(context),
                        child: GlassContainer(
                          blur: 15,
                          opacity: 0.2,
                          padding: const EdgeInsets.all(12),
                          borderRadius: BorderRadius.circular(20),
                          child: const Icon(
                            Icons.delete_sweep_rounded,
                            color: Colors.redAccent,
                            size: 20,
                          ),
                        ),
                      )
                    else if (!isFavorites)
                      GestureDetector(
                        onTap: () => _confirmDeletePlaylist(context),
                        child: GlassContainer(
                          blur: 15,
                          opacity: 0.2,
                          padding: const EdgeInsets.all(12),
                          borderRadius: BorderRadius.circular(20),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.redAccent,
                            size: 20,
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 44), // Alignment spacer
                  ],
                ),
              ),

              // Playlist content depending on state
              Expanded(
                child: isFavorites
                    ? ValueListenableBuilder<List<MusicTrack>>(
                        valueListenable: playlistService.favoritesNotifier,
                        builder: (context, tracks, child) {
                          return _buildTrackList(context, tracks);
                        },
                      )
                    : isHistory
                    ? ValueListenableBuilder<List<MusicTrack>>(
                        valueListenable: playlistService.historyNotifier,
                        builder: (context, tracks, child) {
                          return _buildTrackList(context, tracks);
                        },
                      )
                    : ValueListenableBuilder<Map<String, List<MusicTrack>>>(
                        valueListenable: playlistService.playlistsNotifier,
                        builder: (context, playlists, child) {
                          final tracks = playlists[playlistName] ?? [];
                          return _buildTrackList(context, tracks);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrackList(BuildContext context, List<MusicTrack> tracks) {
    if (tracks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isFavorites
                  ? Icons.favorite_border_rounded
                  : isHistory
                  ? Icons.history_rounded
                  : Icons.library_music_rounded,
              size: 64,
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No tracks here yet',
              style: TextStyle(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.6),
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isFavorites
                  ? 'Favorite tracks while listening to see them here!'
                  : isHistory
                  ? 'Tracks will appear here as you listen!'
                  : 'Add songs to this playlist from YouTube Search!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.4),
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Play / Shuffle Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _playTrack(context, tracks.first),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Play'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VinandiTheme.teal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    final shuffled = List<MusicTrack>.from(tracks)..shuffle();
                    _playTrack(context, shuffled.first);
                  },
                  icon: Icon(
                    Icons.shuffle_rounded,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  label: Text(
                    'Shuffle',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.2),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Tracks Scrollable List
        Expanded(
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            itemCount: tracks.length,
            itemBuilder: (context, index) {
              final track = tracks[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                child: GlassContainer(
                  blur: 15,
                  opacity: 0.08,
                  borderRadius: BorderRadius.circular(20),
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      // Thumbnail
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          track.artUrl,
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                width: 48,
                                height: 48,
                                color: Colors.grey[800],
                                child: const Icon(
                                  Icons.music_note,
                                  color: Colors.white30,
                                ),
                              ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Text Metadata
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              track.artist,
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.6),
                                fontSize: 13,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),

                      // Actions
                      IconButton(
                        icon: const Icon(Icons.play_arrow_rounded),
                        color: VinandiTheme.gold,
                        onPressed: () => _playTrack(context, track),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.4),
                        onPressed: () async {
                          final playlistService = getIt<PlaylistService>();
                          if (isFavorites) {
                            await playlistService.toggleFavorite(track);
                          } else if (isHistory) {
                            await playlistService.removeTrackFromHistory(track);
                          } else {
                            await playlistService.removeTrackFromPlaylist(
                              playlistName,
                              track,
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
