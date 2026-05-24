import 'package:flutter/material.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/theme/neo_shadow.dart';
import '../../core/theme/app_theme.dart';
import '../../core/models/track.dart';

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
                      const SnackBar(content: Text('Favorites coming soon!')),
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

            // Welcome / Empty State CTA
            GlassContainer(
              blur: 15,
              opacity: Theme.of(context).brightness == Brightness.dark ? 0.12 : 0.06,
              padding: const EdgeInsets.all(24),
              borderRadius: BorderRadius.circular(24),
              child: Column(
                children: [
                  Icon(
                    Icons.music_note_rounded,
                    size: 48,
                    color: VinandiTheme.teal,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Welcome to Vinandi',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Search YouTube Music to stream your favorite songs, or import local audio files from your device.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      ElevatedButton.icon(
                        onPressed: onNavigateToSearch,
                        icon: const Icon(Icons.travel_explore_rounded, size: 18),
                        label: const Text('YouTube Search'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: VinandiTheme.pink,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: onPickLocalAudio,
                        icon: const Icon(Icons.folder_open_rounded, size: 18),
                        label: const Text('Import File'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: VinandiTheme.teal,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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
