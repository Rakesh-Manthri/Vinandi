import 'package:flutter/material.dart';
import 'saavn_link.dart';
import '../../features/search/catalog.dart';
import 'package:share_plus/share_plus.dart';
import 'package:audio_service/audio_service.dart';
import '../models/track.dart';
import '../di/service_locator.dart';
import '../services/audio_handler.dart';
import '../services/music_provider.dart';
import '../services/playlist_service.dart';
import '../services/download_service.dart';
import '../widgets/glass_container.dart';
import '../theme/neo_shadow.dart';

void showTrackContextMenu(BuildContext context, MusicTrack track) {
  final parent = context;
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(
      alpha: 0.15,
    ), // Soft dimming so glass stays visible
    isScrollControlled: true,
    builder: (context) {
      final isDark = Theme.of(context).brightness == Brightness.dark;

      return SingleChildScrollView(
        child: Padding(
          // Give it small horizontal padding to create a floating glass card look
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: GlassContainer(
            opacity: isDark ? 0.1 : 0.5,
            shadows: NeoShadow.getLiquidGlassShadow(context),
            padding: const EdgeInsets.all(24),
            borderRadius: BorderRadius.circular(
              32,
            ), // Completely rounded modern aesthetics
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Pull-down handle indicator modeled explicitly as clear pill button
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Track Info Header
                Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.network(
                          track.artUrl,
                          cacheWidth: 144,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                width: 56,
                                height: 56,
                                color: Colors.grey[900],
                                child: const Icon(
                                  Icons.music_note,
                                  color: Colors.white54,
                                ),
                              ),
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
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withValues(alpha: 0.6),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                if (track.isYouTube)
                  _buildContextTile(
                    context,
                    icon: Icons.radio,
                    title: 'Start radio',
                    onTap: () {
                      Navigator.pop(context);
                      (getIt<AudioHandler>() as MyAudioHandler).startRadio(
                        track,
                      );
                    },
                  ),
                _buildContextTile(
                  context,
                  icon: Icons.open_in_new,
                  title: 'Find on JioSaavn',
                  onTap: () {
                    Navigator.pop(context);
                    openSaavn(parent, '${track.title} ${track.artist}');
                  },
                ),
                if (track.artistId != null)
                  _buildContextTile(
                    context,
                    icon: Icons.person,
                    title: 'View artist',
                    onTap: () {
                      Navigator.pop(context);
                      openCatalog(parent, track.artist, {
                        'browseId': track.artistId,
                      });
                    },
                  ),
                if (track.albumId != null)
                  _buildContextTile(
                    context,
                    icon: Icons.album,
                    title: 'View album',
                    onTap: () {
                      Navigator.pop(context);
                      openCatalog(parent, track.album ?? 'Album', {
                        'browseId': track.albumId,
                      });
                    },
                  ),
                _buildContextTile(
                  context,
                  icon: Icons.queue_play_next_rounded,
                  title: 'Play Next',
                  onTap: () {
                    final handler = getIt<AudioHandler>();
                    if (handler is MyAudioHandler) {
                      handler.playNext(track.toMediaItem());
                    }
                    Navigator.pop(context);
                  },
                ),
                _buildContextTile(
                  context,
                  icon: Icons.playlist_add_rounded,
                  title: 'Add to Queue',
                  onTap: () {
                    getIt<AudioHandler>().addQueueItem(track.toMediaItem());
                    Navigator.pop(context);
                  },
                ),
                _buildContextTile(
                  context,
                  icon: getIt<PlaylistService>().isFavorite(track)
                      ? Icons.favorite
                      : Icons.favorite_border,
                  title: getIt<PlaylistService>().isFavorite(track)
                      ? 'Remove from Favorites'
                      : 'Add to Favorites',
                  iconColor: getIt<PlaylistService>().isFavorite(track)
                      ? Colors.pinkAccent
                      : null,
                  onTap: () async {
                    await getIt<PlaylistService>().toggleFavorite(track);
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
                _buildContextTile(
                  context,
                  icon: Icons.folder_special_outlined,
                  title: 'Add to Playlist...',
                  onTap: () {
                    Navigator.pop(context);
                    _showAddToPlaylist(context, track);
                  },
                ),
                if (track.url.startsWith('https://'))
                  _buildContextTile(
                    context,
                    icon: Icons.share_outlined,
                    title: 'Share track',
                    onTap: () {
                      Navigator.pop(context);
                      SharePlus.instance.share(
                        ShareParams(
                          text:
                              '${track.title} — ${track.artist}\n${track.url}',
                        ),
                      );
                    },
                  ),
                if (providerFor(track.provider).canDownload)
                  _buildContextTile(
                    context,
                    icon: Icons.download_done_rounded,
                    title: 'Download Offline',
                    onTap: () async {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('See Library → Downloads for progress'),
                        ),
                      );
                      Navigator.pop(context);
                      await getIt<DownloadService>().downloadTrack(track);
                    },
                  ),
              ],
            ),
          ),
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
      final isDark = Theme.of(context).brightness == Brightness.dark;

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: GlassContainer(
          opacity: isDark ? 0.1 : 0.5,
          shadows: NeoShadow.getLiquidGlassShadow(context),
          padding: const EdgeInsets.all(24),
          borderRadius: BorderRadius.circular(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Add to Playlist',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ValueListenableBuilder<Map<String, List<MusicTrack>>>(
                valueListenable: playlistService.playlistsNotifier,
                builder: (context, playlists, child) {
                  final playlistNames = playlists.keys.toList();
                  if (playlistNames.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24.0),
                      child: Center(
                        child: Text(
                          'No custom playlists yet.\nCreate one in the Library tab first!',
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
                  return ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.35,
                    ),
                    child: ListView.builder(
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
                            await playlistService.addTrackToPlaylist(
                              name,
                              track,
                            );
                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Added to "$name"'),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _buildContextTile(
  BuildContext context, {
  required IconData icon,
  required String title,
  required VoidCallback onTap,
  Color? iconColor,
}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    splashColor: Colors.white.withValues(alpha: 0.1),
    highlightColor: Colors.white.withValues(alpha: 0.05),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8.0),
      child: Row(
        children: [
          Icon(
            icon,
            size: 22,
            color:
                iconColor ??
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.9),
              ),
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            size: 16,
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.3),
          ),
        ],
      ),
    ),
  );
}
