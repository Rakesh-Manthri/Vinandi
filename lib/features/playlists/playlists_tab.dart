import 'package:flutter/material.dart';
import 'device_library.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/theme/neo_shadow.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/service_locator.dart';
import '../../core/services/playlist_service.dart';
import 'playlist_detail_screen.dart';
import '../downloads/downloads_screen.dart';

class PlaylistsTab extends StatefulWidget {
  const PlaylistsTab({super.key});

  @override
  State<PlaylistsTab> createState() => _PlaylistsTabState();
}

class _PlaylistsTabState extends State<PlaylistsTab> {
  final _playlistService = getIt<PlaylistService>();

  void _showCreatePlaylistDialog() {
    final controller = TextEditingController();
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
                  'Create Playlist',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: TextField(
                    controller: controller,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Playlist Name',
                      hintStyle: TextStyle(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.4),
                      ),
                      border: InputBorder.none,
                    ),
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
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.15),
                        foregroundColor: Theme.of(
                          context,
                        ).colorScheme.onSurface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        if (controller.text.isNotEmpty) {
                          final name = controller.text;
                          Navigator.pop(context);
                          await _playlistService.createPlaylist(name);
                        }
                      },
                      child: const Text('Create'),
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
    return AnimatedBuilder(
      animation: Listenable.merge([
        _playlistService.favoritesNotifier,
        _playlistService.playlistsNotifier,
        _playlistService.historyNotifier,
      ]),
      builder: (context, child) {
        final favoritesCount = _playlistService.favoritesNotifier.value.length;
        final historyCount = _playlistService.historyNotifier.value.length;
        final playlists = _playlistService.playlistsNotifier.value;
        final customPlaylistNames = playlists.keys.toList();
        final totalCardsCount =
            customPlaylistNames.length +
            3; // +1 Favorites, +1 Downloads, +1 History

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Library',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  IconButton(
                    tooltip: 'On this device',
                    icon: const Icon(Icons.folder_open),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const DeviceLibrary()),
                    ),
                  ),
                  GestureDetector(
                    onTap: _showCreatePlaylistDialog,
                    child: GlassContainer(
                      blur: 15,
                      opacity: Theme.of(context).brightness == Brightness.dark
                          ? 0.2
                          : 0.1,
                      padding: const EdgeInsets.all(12),
                      borderRadius: BorderRadius.circular(20),
                      child: Icon(
                        Icons.add,
                        color: Theme.of(context).iconTheme.color,
                        size: 24,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Expanded(
                child: GridView.builder(
                  physics: const BouncingScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: totalCardsCount + 1, // +1 for Add Playlist button
                  itemBuilder: (context, index) {
                    if (index == totalCardsCount) {
                      // Add Playlist Button Card
                      return GestureDetector(
                        onTap: _showCreatePlaylistDialog,
                        child: GlassContainer(
                          blur: 15,
                          opacity:
                              Theme.of(context).brightness == Brightness.dark
                              ? 0.05
                              : 0.03,
                          padding: const EdgeInsets.all(16),
                          borderRadius: BorderRadius.circular(28),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Theme.of(context).colorScheme.onSurface
                                      .withValues(alpha: 0.05),
                                ),
                                child: Icon(
                                  Icons.add_rounded,
                                  color: Theme.of(context).colorScheme.onSurface
                                      .withValues(alpha: 0.6),
                                  size: 32,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Add Playlist',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.onSurface
                                      .withValues(alpha: 0.6),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final bool isFav = index == 0;
                    final bool isDownloads = index == 1;
                    final bool isHistory = index == 2;
                    final String title;
                    final int?
                    count; // null for downloads since we don't listen to download count directly here
                    final List<Color> gradientColors;
                    final IconData icon;

                    if (isFav) {
                      title = 'Favorites';
                      count = favoritesCount;
                      gradientColors = [
                        VinandiTheme.gold,
                        VinandiTheme.offWhite,
                      ];
                      icon = Icons.favorite_rounded;
                    } else if (isDownloads) {
                      title = 'Downloads';
                      count = null;
                      gradientColors = [
                        VinandiTheme.teal,
                        VinandiTheme.offWhite,
                      ];
                      icon = Icons.download_done_rounded;
                    } else if (isHistory) {
                      title = 'History';
                      count = historyCount;
                      gradientColors = [
                        const Color(0xFF7C4DFF),
                        VinandiTheme.teal,
                      ];
                      icon = Icons.history_rounded;
                    } else {
                      final name = customPlaylistNames[index - 3];
                      title = name;
                      count = playlists[name]?.length ?? 0;
                      // Alternate gradient colors based on index
                      gradientColors = index % 2 == 0
                          ? [VinandiTheme.teal, VinandiTheme.gold]
                          : [VinandiTheme.deepTeal, VinandiTheme.teal];
                      icon = Icons.queue_music_rounded;
                    }

                    return GestureDetector(
                      onTap: () {
                        if (isDownloads) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const DownloadsScreen(),
                            ),
                          );
                        } else if (isHistory) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => PlaylistDetailScreen(
                                playlistName: 'History',
                                isHistory: true,
                              ),
                            ),
                          );
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => PlaylistDetailScreen(
                                playlistName: title,
                                isFavorites: isFav,
                              ),
                            ),
                          );
                        }
                      },
                      child: GlassContainer(
                        blur: 15,
                        opacity: 0.1,
                        padding: const EdgeInsets.all(16),
                        borderRadius: BorderRadius.circular(28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: gradientColors,
                                  ),
                                  boxShadow: NeoShadow.softLift,
                                ),
                                child: Center(
                                  child: Icon(
                                    icon,
                                    size: 36,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              title,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            if (count != null)
                              Text(
                                '$count songs',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.onSurface
                                      .withValues(alpha: 0.6),
                                  fontSize: 12,
                                ),
                              )
                            else
                              Text(
                                'Offline tracks',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.onSurface
                                      .withValues(alpha: 0.6),
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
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
}
