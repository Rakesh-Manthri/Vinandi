import 'package:flutter/material.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/models/track.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/track_context_menu.dart';
import '../../core/theme/neo_shadow.dart';
import '../../core/di/service_locator.dart';
import '../../core/services/youtube_service.dart';
import '../../core/services/playlist_service.dart';
import '../playlists/playlist_detail_screen.dart';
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

  List<dynamic> _chips = [];
  List<Map<String, dynamic>> _dynamicSections = [];
  bool _isLoadingHighlights = true;
  bool _isLoadingFeed = true;
  String? _highlightsError;
  String? _feedError;

  @override
  void initState() {
    super.initState();
    _loadHomepageData();
  }

  Future<void> _loadHomepageData() async {
    if (!mounted) return;
    setState(() {
      _isLoadingHighlights = true;
      _isLoadingFeed = true;
      _highlightsError = null;
      _feedError = null;
    });

    final historyKeepListening = _playlistService.getKeepListening();
    final historyQuickPicks = _playlistService.getQuickPicks();

    setState(() {
      _keepListening = historyKeepListening;
      _quickPicks = historyQuickPicks;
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
      final feed = await _youtubeService.getHomeFeed();
      if (mounted) {
        setState(() {
          _chips = feed['chips'] ?? [];
          _dynamicSections = List<Map<String, dynamic>>.from(feed['sections'] ?? []);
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
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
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
              const SizedBox(height: 24),

              // Chips Row
              if (_chips.isNotEmpty)
                SizedBox(
                  height: 40,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: _chips.length,
                    itemBuilder: (context, index) {
                      final chip = _chips[index];
                      final isSelected = chip['isPrimary'] == true;
                      return Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: GestureDetector(
                          onTap: () async {
                            if (chip['endpoint'] != null) {
                              setState(() {
                                _isLoadingFeed = true;
                                _chips = _chips.map((c) {
                                  c['isPrimary'] = c == chip;
                                  return c;
                                }).toList();
                              });
                              try {
                                final feed = await _youtubeService.getHomeFeedContinuation(chip['endpoint']);
                                if (mounted) {
                                  setState(() {
                                    _dynamicSections = List<Map<String, dynamic>>.from(feed['sections'] ?? []);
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
                          },
                          child: GlassContainer(
                            blur: 15,
                            opacity: isSelected ? 0.3 : 0.1,
                            borderRadius: BorderRadius.circular(20),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: Center(
                              child: Text(
                                chip['text'] ?? '',
                                style: TextStyle(
                                  color: isSelected ? VinandiTheme.gold : Theme.of(context).colorScheme.onSurface,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 24),

              // Dynamic Playlists row
              _buildPlaylistsSection(),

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

              // Quick Picks (only if history exists)
              if (_quickPicks.isNotEmpty)
                _buildTrackSection(
                  title: 'Quick Picks',
                  tracks: _quickPicks,
                  isLoading: false,
                  error: null,
                ),

              // Keep Listening (only if history exists)
              if (_keepListening.isNotEmpty)
                _buildTrackSection(
                  title: 'Keep Listening',
                  tracks: _keepListening,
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
                final contents = section['contents'] as List<dynamic>? ?? [];

                // Filter only playable songs (must have videoId and title)
                final playableTracks = contents
                    .where((item) => item['videoId'] != null && item['title'] != null)
                    .map<MusicTrack>((item) {
                      final title = item['title'];
                      final videoId = item['videoId'];
                      final artistsList = item['artists'] as List<dynamic>? ?? [];
                      final artistName = artistsList.isNotEmpty ? artistsList.first['name'] : 'Unknown Artist';
                      final thumbnails = item['thumbnails'] as List<dynamic>? ?? [];
                      final artUrl = thumbnails.isNotEmpty ? thumbnails.first['url'] : '';

                      return MusicTrack(
                        id: videoId,
                        title: title,
                        artist: artistName,
                        url: 'https://youtube.com/watch?v=$videoId',
                        artUrl: artUrl,
                        isYouTube: true,
                      );
                    }).toList();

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
                  final noFavorites = _playlistService.favoritesNotifier.value.isEmpty;
                  final noPlaylists = _playlistService.playlistsNotifier.value.isEmpty;
                  if (noFavorites && noPlaylists) {
                    return child!;
                  }
                  return const SizedBox.shrink();
                },
                child: GlassContainer(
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
                            onPressed: widget.onNavigateToSearch,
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
                            onPressed: widget.onPickLocalAudio,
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
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlaylistsSection() {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _playlistService.favoritesNotifier,
        _playlistService.playlistsNotifier,
      ]),
      builder: (context, child) {
        final favoritesCount = _playlistService.favoritesNotifier.value.length;
        final playlists = _playlistService.playlistsNotifier.value;
        final customPlaylistNames = playlists.keys.toList();

        final List<_PlaylistCardData> playlistCards = [];

        playlistCards.add(_PlaylistCardData(
          title: 'Favorites',
          count: favoritesCount,
          isFavorites: true,
          gradientColors: [VinandiTheme.gold, VinandiTheme.offWhite],
        ));

        for (int i = 0; i < customPlaylistNames.length; i++) {
          final name = customPlaylistNames[i];
          final count = playlists[name]?.length ?? 0;
          playlistCards.add(_PlaylistCardData(
            title: name,
            count: count,
            isFavorites: false,
            gradientColors: i % 2 == 0
                ? [VinandiTheme.teal, VinandiTheme.gold]
                : [VinandiTheme.deepTeal, VinandiTheme.teal],
          ));
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Your Playlists',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                GestureDetector(
                  onTap: widget.onNavigateToPlaylists,
                  child: const Text(
                    'See All',
                    style: TextStyle(
                      color: VinandiTheme.gold,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 170,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: playlistCards.length,
                itemBuilder: (context, index) {
                  final playlist = playlistCards[index];
                  return Container(
                    width: 140,
                    margin: const EdgeInsets.only(right: 16),
                    child: GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PlaylistDetailScreen(
                              playlistName: playlist.title,
                              isFavorites: playlist.isFavorites,
                            ),
                          ),
                        );
                      },
                      child: GlassContainer(
                        blur: 15,
                        opacity: 0.1,
                        padding: const EdgeInsets.all(12),
                        borderRadius: BorderRadius.circular(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: playlist.gradientColors,
                                  ),
                                  boxShadow: NeoShadow.softLift,
                                ),
                                child: Center(
                                  child: Icon(
                                    playlist.isFavorites
                                        ? Icons.favorite_rounded
                                        : Icons.queue_music_rounded,
                                    size: 32,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              playlist.title,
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
                              '${playlist.count} songs',
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.6),
                                fontSize: 11,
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
      },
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
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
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
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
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
                                    loadingBuilder: (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return Container(
                                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
                                        child: const Center(
                                          child: SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              valueColor: AlwaysStoppedAnimation<Color>(VinandiTheme.gold),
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
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.6),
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
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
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
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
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
                return Container(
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
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Container(
                                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
                                  child: const Center(
                                    child: SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(VinandiTheme.gold),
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
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.6),
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 14,
              width: 90,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              height: 10,
              width: 60,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.03),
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

class _PlaylistCardData {
  final String title;
  final int count;
  final bool isFavorites;
  final List<Color> gradientColors;

  const _PlaylistCardData({
    required this.title,
    required this.count,
    required this.isFavorites,
    required this.gradientColors,
  });
}
