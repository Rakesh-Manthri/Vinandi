import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import '../models/track.dart';
import '../di/service_locator.dart';
import '../services/audio_handler.dart';
import '../services/playlist_service.dart';
import '../services/download_service.dart';
import '../widgets/glass_container.dart';

void showTrackContextMenu(BuildContext context, MusicTrack track) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return GlassContainer(
        blur: 20,
        opacity: Theme.of(context).brightness == Brightness.dark ? 0.25 : 0.15,
        padding: const EdgeInsets.all(24),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
        borderWidth: 1.0,
        borderColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.15),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    track.artUrl,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 48,
                      height: 48,
                      color: Colors.grey[900],
                      child: const Icon(Icons.music_note, color: Colors.white54),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(
                        track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.queue_play_next_rounded),
              title: const Text('Play Next'),
              onTap: () {
                final handler = getIt<AudioHandler>();
                if (handler is MyAudioHandler) {
                  // Wait, how do I get the current index? MyAudioHandler has `player.currentIndex`.
                  final currentIndex = handler.player.currentIndex ?? 0;
                  handler.insertQueueItem(currentIndex + 1, track.toMediaItem());
                }
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Will play next')));
              },
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add_rounded),
              title: const Text('Add to Queue'),
              onTap: () {
                getIt<AudioHandler>().addQueueItem(track.toMediaItem());
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to queue')));
              },
            ),
            const Divider(height: 32),
            ListTile(
              leading: Icon(
                getIt<PlaylistService>().isFavorite(track) ? Icons.favorite : Icons.favorite_border,
                color: getIt<PlaylistService>().isFavorite(track) ? Colors.redAccent : Theme.of(context).colorScheme.onSurface,
              ),
              title: Text(
                getIt<PlaylistService>().isFavorite(track) ? 'Remove from Favorites' : 'Add to Favorites',
              ),
              onTap: () async {
                final isFav = getIt<PlaylistService>().isFavorite(track);
                await getIt<PlaylistService>().toggleFavorite(track);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isFav ? 'Removed from Favorites' : 'Added to Favorites'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              },
            ),
            ListTile(
              leading: Icon(Icons.playlist_add_rounded, color: Theme.of(context).colorScheme.onSurface),
              title: Text('Add to Playlist...', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
              onTap: () {
                Navigator.pop(context);
                _showAddToPlaylist(context, track);
              },
            ),
            if (track.isYouTube)
              ListTile(
                leading: Icon(Icons.download_rounded, color: Theme.of(context).colorScheme.onSurface),
                title: Text('Download', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                onTap: () async {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Downloading "${track.title}"...')),
                  );
                  try {
                    await getIt<DownloadService>().downloadTrack(track);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Download Complete')),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Download Failed: $e')),
                      );
                    }
                  }
                },
              ),
          ],
        ),
      );
    },
  );
}

void _showAddToPlaylist(BuildContext context, MusicTrack track) {
  final playlistService = getIt<PlaylistService>();
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return GlassContainer(
        blur: 20,
        opacity: Theme.of(context).brightness == Brightness.dark ? 0.25 : 0.15,
        padding: const EdgeInsets.all(24),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
        borderWidth: 1.0,
        borderColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.15),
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
                valueListenable: playlistService.playlistsNotifier,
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
                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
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
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                        ),
                        leading: Icon(
                          Icons.playlist_add_rounded,
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                        onTap: () async {
                          await playlistService.addTrackToPlaylist(name, track);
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
