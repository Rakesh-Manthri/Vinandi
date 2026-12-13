import 'package:flutter/material.dart';
import '../search/catalog.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/models/track.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/track_context_menu.dart';
import '../../core/theme/neo_shadow.dart';
import '../../core/di/service_locator.dart';
import '../../core/services/youtube_service.dart';
import '../../core/services/playlist_service.dart';
import '../history/history_screen.dart';

class HomeTab extends StatefulWidget {
  final VoidCallback onPickLocalAudio;
  final Function(MusicTrack track) onPlayTrack;
  final MusicTrack? currentTrack;
  final VoidCallback onNavigateToSearch;
  final VoidCallback onNavigateToPlaylists;
  final VoidCallback onNavigateToFavorites;

  const HomeTab({
    super.key,
    required this.onPickLocalAudio,
    required this.onPlayTrack,
    this.currentTrack,
    required this.onNavigateToSearch,
    required this.onNavigateToPlaylists,
    required this.onNavigateToFavorites,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final _youtubeService = getIt<YouTubeService>();
  final _playlistService = getIt<PlaylistService>();

  List<MusicTrack> _quickPicks = [];
  List<MusicTrack> _keepListening = [];
  List<MusicTrack> _latestReleases = [];
  List<MusicTrack> _popularSongs = [];
  List<MusicAlbum> _popularAlbums = [];
  List<MusicTrack> _forgottenFavorites = [];
  List<MusicTrack> _similarRecommendations = [];

  List<Map<String, dynamic>> _dynamicSections = [];
  bool _isLoadingHighlights = true;
  bool _isLoadingFeed = true;
  String? _highlightsError;
  String? _feedError;
  PageController? _quickPicksController;

  @override
  void initState() {
    super.initState();
    _playlistService.historyNotifier.addListener(_onHistoryChanged);
    _loadHomepageData();
  }

  @override
  void dispose() {
    _playlistService.historyNotifier.removeListener(_onHistoryChanged);
    _quickPicksController?.dispose();
    super.dispose();
  }

  void _onHistoryChanged() {
    if (!mounted) return;
    setState(() {
      _keepListening = _playlistService.getKeepListening();
      _quickPicks = _playlistService.getQuickPicks();
      _forgottenFavorites = _playlistService.getForgottenFavorites();
    });
  }

  Future<void> _loadHomepageData() async {
    if (!mounted) return;
    setState(() {
      _quickPicksController?.dispose();
      _quickPicksController = null;
      _isLoadingHighlights = true;
      _isLoadingFeed = true;
      _highlightsError = null;
      _feedError = null;
    });

    final historyKeepListening = _playlistService.getKeepListening();
    final historyQuickPicks = _playlistService.getQuickPicks();
    final historyForgottenFavorites = _playlistService.getForgottenFavorites();

    setState(() {
      _keepListening = historyKeepListening;
      _quickPicks = historyQuickPicks;
      _forgottenFavorites = historyForgottenFavorites;
    });

    try {
      final results = await Future.wait([
        _youtubeService.getLatestReleases(),
        _youtubeService.getPopularAlbums(),
        _youtubeService.getTrendingSongs(),
      ]);
      if (mounted) {
        setState(() {
          _latestReleases = results[0] as List<MusicTrack>;
          _popularAlbums = results[1] as List<MusicAlbum>;
          _popularSongs = results[2] as List<MusicTrack>;
          _isLoadingHighlights = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _highlightsError = e.toString();
          _isLoadingHighlights = false;
        });
      }
    }

    try {
      if (historyQuickPicks.isNotEmpty) {
        final seedSong = historyQuickPicks.first;
        final recs = await _youtubeService.getRecommendations(seedSong.id);
        if (mounted) {
          setState(() {
            _similarRecommendations = recs.take(15).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading similar recommendations: $e');
    }

    try {
      final feed = await _youtubeService.getHomeFeed();
      if (mounted) {
        setState(() {
          final rawSections = feed['sections'] as List<dynamic>? ?? [];
          _dynamicSections = rawSections
              .whereType<Map>()
              .map((s) => Map<String, dynamic>.from(s))
              .toList();
          _isLoadingFeed = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _feedError = e.toString();
          _isLoadingFeed = false;
        });
      }
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadHomepageData,
      color: VinandiTheme.gold,
      backgroundColor: VinandiTheme.darkBg,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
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
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.7),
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
                        onTap: widget.onPickLocalAudio,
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
                        onTap: widget.onNavigateToSearch,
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
                    onTap: widget.onPickLocalAudio,
                    startColor: VinandiTheme.gold,
                    endColor: VinandiTheme.offWhite,
                  ),
                  _buildShortcutCard(
                    context: context,
                    title: 'Playlists',
                    icon: Icons.playlist_play_rounded,
                    onTap: widget.onNavigateToPlaylists,
                    startColor: VinandiTheme.teal,
                    endColor: VinandiTheme.gold,
                  ),
                  _buildShortcutCard(
                    context: context,
                    title: 'Favorites',
                    icon: Icons.favorite_rounded,
                    onTap: widget.onNavigateToFavorites,
                    startColor: const Color(0xFF1B2329),
                    endColor: VinandiTheme.gold,
                  ),
                  _buildShortcutCard(
                    context: context,
                    title: 'History',
                    icon: Icons.history_rounded,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => HistoryScreen(
                            onPlayTrack: widget.onPlayTrack,
                            currentTrack: widget.currentTrack,
                          ),
                        ),
                      );
                    },
                    startColor: VinandiTheme.deepTeal,
                    endColor: VinandiTheme.teal,
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Quick Picks Hero Carousel
              _buildQuickPicksCarousel(),

              // Speed Dial Section
              _buildSpeedDialSection(),

              _buildTrackSection(
                title: 'Latest Releases',
                tracks: _latestReleases,
                isLoading: _isLoadingHighlights,
                error: _highlightsError,
              ),

              _buildAlbumSection(
                title: 'Popular Albums',
                albums: _popularAlbums,
                isLoading: _isLoadingHighlights,
                error: _highlightsError,
              ),

              _buildTrackSection(
                title: 'Popular Songs',
                tracks: _popularSongs,
                isLoading: _isLoadingHighlights,
                error: _highlightsError,
              ),

              // Keep Listening (only if history exists)
              if (_keepListening.isNotEmpty)
                _buildTrackSection(
                  title: 'Keep Listening',
                  tracks: _keepListening,
                  isLoading: false,
                  error: null,
                ),

              // Forgotten Favorites (only if history exists)
              if (_forgottenFavorites.isNotEmpty)
                _buildTrackSection(
                  title: 'Forgotten Favorites',
                  tracks: _forgottenFavorites,
                  isLoading: false,
                  error: null,
                ),

              // Similar Recommendations
              if (_similarRecommendations.isNotEmpty)
                _buildTrackSection(
                  title: 'Similar Recommendations',
                  tracks: _similarRecommendations,
                  isLoading: false,
                  error: null,
                ),

              // Loading Feed State
              if (_isLoadingFeed)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: CircularProgressIndicator(color: VinandiTheme.gold),
                  ),
                ),

              if (_feedError != null)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Error loading feed: $_feedError',
                    style: const TextStyle(color: Colors.redAccent),
                  ),
                ),

              // Dynamic Home Feed Sections (from yt_music)
              ..._dynamicSections.map((section) {
                final playableTracks = _youtubeService.tracksFromMusicSections([
                  section,
                ]);
                final pages = _youtubeService.collections([section]);
                if (playableTracks.isEmpty && pages.isNotEmpty) {
                  return _buildAlbumSection(
                    title: section['title'] ?? 'Explore',
                    albums: pages,
                    isLoading: false,
                    error: null,
                  );
                }
                if (playableTracks.isEmpty) return const SizedBox.shrink();

                return _buildTrackSection(
                  title: section['title'] ?? 'Section',
                  tracks: playableTracks,
                  isLoading: false,
                  error: null,
                );
              }),

              const SizedBox(height: 32),

              // Welcome / Empty State CTA (only show when not playing and no playlist data)
              AnimatedBuilder(
                animation: Listenable.merge([
                  _playlistService.favoritesNotifier,
                  _playlistService.playlistsNotifier,
                ]),
                builder: (context, child) {
                  final noFavorites =
                      _playlistService.favoritesNotifier.value.isEmpty;
                  final noPlaylists =
                      _playlistService.playlistsNotifier.value.isEmpty;
                  if (noFavorites && noPlaylists) {
                    return child!;
                  }
                  return const SizedBox.shrink();
                },
                child: GlassContainer(
                  blur: 15,
                  opacity: Theme.of(context).brightness == Brightness.dark
                      ? 0.12
                      : 0.06,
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
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.6),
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
                            onPressed: widget.onNavigateToSearch,
                            icon: const Icon(
                              Icons.travel_explore_rounded,
                              size: 18,
                            ),
                            label: const Text('YouTube Search'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: VinandiTheme.pink,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 11,
                              ),
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: widget.onPickLocalAudio,
                            icon: const Icon(
                              Icons.folder_open_rounded,
                              size: 18,
                            ),
                            label: const Text('Import File'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: VinandiTheme.teal,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrackSection({
    required String title,
    required List<MusicTrack> tracks,
    required bool isLoading,
    required String? error,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 32),
        Text(
          title,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        if (isLoading)
          SizedBox(
            height: 195,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 4,
              itemBuilder: (context, index) {
                return _buildTrackSkeletonCard();
              },
            ),
          )
        else if (error != null)
          GlassContainer(
            blur: 15,
            opacity: 0.08,
            padding: const EdgeInsets.all(24),
            borderRadius: BorderRadius.circular(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Failed to load songs. Make sure you are connected to the internet.',
                    style: TextStyle(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.7),
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  onPressed: _loadHomepageData,
                  icon: const Icon(Icons.refresh_rounded),
                  color: VinandiTheme.gold,
                ),
              ],
            ),
          )
        else if (tracks.isEmpty)
          GlassContainer(
            blur: 15,
            opacity: 0.08,
            padding: const EdgeInsets.all(24),
            borderRadius: BorderRadius.circular(20),
            child: Center(
              child: Text(
                'No songs found.',
                style: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.7),
                  fontSize: 14,
                ),
              ),
            ),
          )
        else
          SizedBox(
            height: 195,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: tracks.length,
              itemBuilder: (context, index) {
                final track = tracks[index];
                return Container(
                  width: 135,
                  margin: const EdgeInsets.only(right: 16),
                  child: GestureDetector(
                    onTap: () => widget.onPlayTrack(track),
                    onLongPress: () => showTrackContextMenu(context, track),
                    child: GlassContainer(
                      blur: 15,
                      opacity: 0.1,
                      padding: const EdgeInsets.all(10),
                      borderRadius: BorderRadius.circular(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Image.network(
                                    track.artUrl,
                                    width: double.infinity,
                                    height: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(
                                        color: VinandiTheme.deepTeal,
                                        child: const Center(
                                          child: Icon(
                                            Icons.music_note_rounded,
                                            size: 32,
                                            color: VinandiTheme.gold,
                                          ),
                                        ),
                                      );
                                    },
                                    loadingBuilder:
                                        (context, child, loadingProgress) {
                                          if (loadingProgress == null) {
                                            return child;
                                          }
                                          return Container(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface
                                                .withValues(alpha: 0.05),
                                            child: const Center(
                                              child: SizedBox(
                                                width: 20,
                                                height: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                        Color
                                                      >(VinandiTheme.gold),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                  ),
                                ),
                                Positioned(
                                  right: 8,
                                  bottom: 8,
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.black54,
                                    ),
                                    child: const Icon(
                                      Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            track.title,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            track.artist,
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withValues(alpha: 0.6),
                              fontSize: 11,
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
      ],
    );
  }

  Widget _buildAlbumSection({
    required String title,
    required List<MusicAlbum> albums,
    required bool isLoading,
    required String? error,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 32),
        Text(
          title,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        if (isLoading)
          SizedBox(
            height: 195,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 4,
              itemBuilder: (context, index) => _buildTrackSkeletonCard(),
            ),
          )
        else if (error != null)
          GlassContainer(
            blur: 15,
            opacity: 0.08,
            padding: const EdgeInsets.all(24),
            borderRadius: BorderRadius.circular(20),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Failed to load albums. Pull down to refresh.',
                    style: TextStyle(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.7),
                      fontSize: 14,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _loadHomepageData,
                  icon: const Icon(Icons.refresh_rounded),
                  color: VinandiTheme.gold,
                ),
              ],
            ),
          )
        else if (albums.isEmpty)
          GlassContainer(
            blur: 15,
            opacity: 0.08,
            padding: const EdgeInsets.all(24),
            borderRadius: BorderRadius.circular(20),
            child: Center(
              child: Text(
                'No albums found.',
                style: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.7),
                  fontSize: 14,
                ),
              ),
            ),
          )
        else
          SizedBox(
            height: 195,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: albums.length,
              itemBuilder: (context, index) {
                final album = albums[index];
                return GestureDetector(
                  onTap: () =>
                      openCatalog(context, album.title, {'browseId': album.id}),
                  child: Container(
                    width: 135,
                    margin: const EdgeInsets.only(right: 16),
                    child: GlassContainer(
                      blur: 15,
                      opacity: 0.1,
                      padding: const EdgeInsets.all(10),
                      borderRadius: BorderRadius.circular(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.network(
                                album.artUrl,
                                width: double.infinity,
                                height: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: VinandiTheme.deepTeal,
                                    child: const Center(
                                      child: Icon(
                                        Icons.album_rounded,
                                        size: 34,
                                        color: VinandiTheme.gold,
                                      ),
                                    ),
                                  );
                                },
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return Container(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withValues(alpha: 0.05),
                                        child: const Center(
                                          child: SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: VinandiTheme.gold,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            album.title,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            album.artist,
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withValues(alpha: 0.6),
                              fontSize: 11,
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
      ],
    );
  }

  Widget _buildTrackSkeletonCard() {
    return Container(
      width: 135,
      margin: const EdgeInsets.only(right: 16),
      child: GlassContainer(
        blur: 15,
        opacity: 0.06,
        padding: const EdgeInsets.all(10),
        borderRadius: BorderRadius.circular(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.05),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 14,
              width: 90,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.05),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              height: 10,
              width: 60,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.03),
              ),
            ),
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
              child: Icon(icon, color: Colors.white, size: 20),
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

  Widget _buildQuickPicksCarousel() {
    if (_quickPicks.isEmpty) return const SizedBox.shrink();
    _quickPicksController ??= PageController(
      viewportFraction: 0.75,
      initialPage: _quickPicks.length ~/ 2,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 32),
        Text(
          'Quick Picks',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 220,
          child: PageView.builder(
            controller: _quickPicksController!,
            physics: const BouncingScrollPhysics(),
            itemCount: _quickPicks.length,
            itemBuilder: (context, index) {
              final track = _quickPicks[index];
              final isCurrent = widget.currentTrack?.id == track.id;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                child: GestureDetector(
                  onTap: () => widget.onPlayTrack(track),
                  onLongPress: () => showTrackContextMenu(context, track),
                  child: GlassContainer(
                    blur: 15,
                    opacity: isCurrent ? 0.22 : 0.12,
                    padding: const EdgeInsets.all(12),
                    borderRadius: BorderRadius.circular(24),
                    borderColor: isCurrent ? VinandiTheme.gold : Colors.white10,
                    borderWidth: isCurrent ? 1.5 : 1.0,
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.network(
                            track.artUrl,
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                                  color: VinandiTheme.deepTeal,
                                  child: const Center(
                                    child: Icon(
                                      Icons.music_note,
                                      color: VinandiTheme.gold,
                                      size: 48,
                                    ),
                                  ),
                                ),
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Colors.black87],
                            ),
                          ),
                        ),
                        if (isCurrent)
                          Positioned(
                            top: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: VinandiTheme.gold.withValues(alpha: 0.9),
                              ),
                              child: const Icon(
                                Icons.volume_up,
                                color: Colors.black,
                                size: 16,
                              ),
                            ),
                          ),
                        Positioned(
                          bottom: 16,
                          left: 16,
                          right: 16,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                track.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                track.artist,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSpeedDialSection() {
    if (_quickPicks.isEmpty) return const SizedBox.shrink();
    final speedDialList = _quickPicks.take(11).toList();
    final totalItems = speedDialList.length + 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 32),
        Text(
          'Speed Dial',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 260,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.62,
            ),
            itemCount: totalItems,
            itemBuilder: (context, index) {
              if (index == speedDialList.length) {
                return GestureDetector(
                  onTap: () {
                    if (speedDialList.isNotEmpty) {
                      final randomSong =
                          speedDialList[(DateTime.now()
                                  .millisecondsSinceEpoch) %
                              speedDialList.length];
                      widget.onPlayTrack(randomSong);
                    }
                  },
                  child: GlassContainer(
                    blur: 15,
                    opacity: 0.15,
                    padding: const EdgeInsets.all(8),
                    borderRadius: BorderRadius.circular(16),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.casino_outlined,
                            color: VinandiTheme.gold,
                            size: 24,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Random Play',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: VinandiTheme.gold,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              final track = speedDialList[index];
              final isCurrent = widget.currentTrack?.id == track.id;
              return GestureDetector(
                onTap: () => widget.onPlayTrack(track),
                onLongPress: () => showTrackContextMenu(context, track),
                child: GlassContainer(
                  blur: 15,
                  opacity: isCurrent ? 0.22 : 0.08,
                  padding: const EdgeInsets.all(8),
                  borderRadius: BorderRadius.circular(16),
                  borderColor: isCurrent ? VinandiTheme.gold : Colors.white10,
                  borderWidth: isCurrent ? 1.5 : 1.0,
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          track.artUrl,
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                width: 48,
                                height: 48,
                                color: Colors.grey[900],
                                child: const Icon(
                                  Icons.music_note,
                                  color: Colors.white54,
                                  size: 24,
                                ),
                              ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              style: TextStyle(
                                color: isCurrent
                                    ? VinandiTheme.gold
                                    : Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              track.artist,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (isCurrent)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Icon(
                            Icons.volume_up,
                            color: VinandiTheme.gold,
                            size: 14,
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
    );
  }
}
