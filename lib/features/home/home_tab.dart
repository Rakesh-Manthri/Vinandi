import 'package:flutter/material.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/theme/neo_shadow.dart';
import '../../core/theme/app_theme.dart';
import '../../core/models/track.dart';
import '../../core/constants/sample_tracks.dart';

class HomeTab extends StatelessWidget {
  final VoidCallback onPickLocalAudio;
  final Function(MusicTrack track) onPlayTrack;
  final MusicTrack? currentTrack;
  final VoidCallback onNavigateToSearch;
  final VoidCallback onNavigateToPlaylists;

  const HomeTab({
    super.key,
    required this.onPickLocalAudio,
    required this.onPlayTrack,
    this.currentTrack,
    required this.onNavigateToSearch,
    required this.onNavigateToPlaylists,
  });

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getGreeting(),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Vinandi',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: onPickLocalAudio,
                    child: GlassContainer(
                      blur: 15,
                      opacity: 0.2,
                      padding: const EdgeInsets.all(12),
                      borderRadius: BorderRadius.circular(20),
                      child: Icon(
                        Icons.folder_open_rounded,
                        color: Theme.of(context).iconTheme.color,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: onNavigateToSearch,
                    child: GlassContainer(
                      blur: 15,
                      opacity: 0.2,
                      padding: const EdgeInsets.all(12),
                      borderRadius: BorderRadius.circular(20),
                      child: Icon(
                        Icons.search,
                        color: Theme.of(context).iconTheme.color,
                        size: 24,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 32),

          // Shortcut Grid (2x2)
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 2.2,
            children: [
              _buildShortcutCard(
                context: context,
                title: 'Local Import',
                icon: Icons.add_to_photos_rounded,
                onTap: onPickLocalAudio,
                startColor: VinandiTheme.gold,
                endColor: VinandiTheme.offWhite,
              ),
              _buildShortcutCard(
                context: context,
                title: 'Playlists',
                icon: Icons.playlist_play_rounded,
                onTap: onNavigateToPlaylists,
                startColor: VinandiTheme.teal,
                endColor: VinandiTheme.gold,
              ),
              _buildShortcutCard(
                context: context,
                title: 'Favorites',
                icon: Icons.favorite_rounded,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Favorites loaded! (Demo)')),
                  );
                },
                startColor: const Color(0xFF1B2329),
                endColor: VinandiTheme.gold,
              ),
              _buildShortcutCard(
                context: context,
                title: 'Search',
                icon: Icons.explore_rounded,
                onTap: onNavigateToSearch,
                startColor: VinandiTheme.deepTeal,
                endColor: VinandiTheme.teal,
              ),
            ],
          ),

          const SizedBox(height: 36),

          // Recently Played (Horizontal Scroll Carousel)
          Text(
            'Recently Played',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: sampleTracks.length,
              itemBuilder: (context, index) {
                final track = sampleTracks[index];
                final isCurrent = currentTrack?.id == track.id;
                return GestureDetector(
                  onTap: () => onPlayTrack(track),
                  child: Container(
                    margin: const EdgeInsets.only(right: 16),
                    width: 140,
                    child: GlassContainer(
                      blur: 15,
                      opacity: isCurrent ? 0.25 : 0.15,
                      padding: const EdgeInsets.all(12),
                      borderRadius: BorderRadius.circular(24),
                      borderWidth: isCurrent ? 1.5 : 1.0,
                      borderColor: isCurrent ? VinandiTheme.gold : Colors.white10,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.network(
                                track.artUrl,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                  color: Colors.grey[900],
                                  child: const Icon(Icons.music_note, color: Colors.white54),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            track.title,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            track.artist,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 36),

          // Suggested Songs
          Text(
            'Recommended for You',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sampleTracks.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final track = sampleTracks[index];
              final isCurrent = currentTrack?.id == track.id;
              return GestureDetector(
                onTap: () => onPlayTrack(track),
                child: GlassContainer(
                  blur: 10,
                  opacity: isCurrent ? 0.2 : 0.1,
                  padding: const EdgeInsets.all(12),
                  borderRadius: BorderRadius.circular(20),
                  borderWidth: isCurrent ? 1.5 : 1.0,
                  borderColor: isCurrent ? VinandiTheme.teal : Colors.white10,
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          track.artUrl,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                            width: 56,
                            height: 56,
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
                              style: TextStyle(
                                color: isCurrent ? VinandiTheme.teal : Theme.of(context).colorScheme.onSurface,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              track.artist,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                                fontSize: 13,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (isCurrent)
                        const Icon(
                          Icons.volume_up_rounded,
                          color: VinandiTheme.gold,
                          size: 20,
                        )
                      else
                        Icon(
                          Icons.play_arrow_rounded,
                          color: Theme.of(context).iconTheme.color?.withValues(alpha: 0.6),
                          size: 20,
                        ),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    ),
    );
  }

  Widget _buildShortcutCard({
    required BuildContext context,
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    required Color startColor,
    required Color endColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: GlassContainer(
        blur: 15,
        opacity: 0.12,
        padding: const EdgeInsets.all(12),
        borderRadius: BorderRadius.circular(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [startColor, endColor],
                ),
                boxShadow: NeoShadow.softLift,
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
