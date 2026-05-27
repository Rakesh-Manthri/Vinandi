import 'package:flutter/material.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/models/track.dart';
import '../../core/services/youtube_service.dart';
import '../../core/widgets/track_context_menu.dart';
import '../../core/di/service_locator.dart';

class SearchTab extends StatefulWidget {
  final Function(MusicTrack track) onPlayTrack;
  final MusicTrack? currentTrack;

  const SearchTab({
    super.key,
    required this.onPlayTrack,
    this.currentTrack,
  });

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  final TextEditingController _searchController = TextEditingController();

  // YouTube search state
  bool _isLoading = false;
  List<MusicTrack> _youtubeTracks = [];
  String _errorMessage = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      final ytService = getIt<YouTubeService>();
      final results = await ytService.searchSongs(query);
      setState(() {
        _youtubeTracks = results;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Search failed: $e';
      });
      debugPrint("YouTube search error: $e");
    }
  }

  void _showTrackActions(MusicTrack track) {
    showTrackContextMenu(context, track);
  }


  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Search & Library',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 24),

          // Search Field in Glass Box
          GlassContainer(
            blur: 15,
            opacity: Theme.of(context).brightness == Brightness.dark ? 0.12 : 0.06,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            borderRadius: BorderRadius.circular(20),
            child: TextField(
              controller: _searchController,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 16),
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _performSearch(),
              decoration: InputDecoration(
                icon: GestureDetector(
                  onTap: _performSearch,
                  child: Icon(
                    Icons.search,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                ),
                hintText: 'Search YouTube Music...',
                hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4)),
                border: InputBorder.none,
                suffixIcon: _searchController.text.isNotEmpty
                    ? GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          setState(() {
                            _youtubeTracks = [];
                          });
                        },
                        child: Icon(Icons.clear, color: Theme.of(context).iconTheme.color),
                      )
                    : null,
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Search Results
          Expanded(
            child: _buildYouTubeResults(),
          ),
        ],
      ),
    );
  }

  Widget _buildYouTubeResults() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).colorScheme.secondary),
            ),
            const SizedBox(height: 16),
            Text(
              'Searching YouTube...',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                fontSize: 15,
              ),
            ),
          ],
        ),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded, size: 64, color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.6)),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0),
              child: Text(
                _errorMessage,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                  fontSize: 15,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _performSearch,
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.secondary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_searchController.text.trim().isEmpty && _youtubeTracks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.youtube_searched_for_rounded,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24),
            ),
            const SizedBox(height: 16),
            Text(
              'Type a song name and press Search',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    if (_youtubeTracks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 64, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24)),
            const SizedBox(height: 16),
            Text(
              'No YouTube videos found',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      itemCount: _youtubeTracks.length,
      itemBuilder: (context, index) {
        final track = _youtubeTracks[index];
        final isCurrent = widget.currentTrack?.id == track.id;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: GestureDetector(
            onTap: () => widget.onPlayTrack(track),
            child: GlassContainer(
              blur: 10,
              opacity: isCurrent ? 0.2 : 0.08,
              padding: const EdgeInsets.all(12),
              borderRadius: BorderRadius.circular(20),
              borderWidth: isCurrent ? 1.5 : 1.0,
              borderColor: isCurrent ? Theme.of(context).colorScheme.secondary : Colors.white10,
              child: Row(
                children: [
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
                            color: isCurrent ? Theme.of(context).colorScheme.secondary : Theme.of(context).colorScheme.onSurface,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'YouTube',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.secondary,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                track.artist,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (isCurrent)
                    Icon(
                      Icons.volume_up_rounded,
                      color: Theme.of(context).colorScheme.secondary,
                      size: 18,
                    ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _showTrackActions(track),
                    child: Icon(
                      Icons.more_vert_rounded,
                      color: Theme.of(context).iconTheme.color?.withValues(alpha: 0.6),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
