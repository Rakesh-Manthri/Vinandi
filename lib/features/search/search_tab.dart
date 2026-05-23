import 'package:flutter/material.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/models/track.dart';
import '../../core/constants/sample_tracks.dart';
import '../../core/theme/app_theme.dart';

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
  List<MusicTrack> _filteredTracks = sampleTracks;
  String _sortBy = 'title'; // 'title', 'artist'

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredTracks = sampleTracks.where((track) {
        return track.title.toLowerCase().contains(query) ||
            track.artist.toLowerCase().contains(query);
      }).toList();
      _sortTracks();
    });
  }

  void _sortTracks() {
    if (_sortBy == 'title') {
      _filteredTracks.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    } else if (_sortBy == 'artist') {
      _filteredTracks.sort((a, b) => a.artist.toLowerCase().compareTo(b.artist.toLowerCase()));
    }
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
          const SizedBox(height: 16),

          // Search Field in Glass Box
          GlassContainer(
            blur: 15,
            opacity: Theme.of(context).brightness == Brightness.dark ? 0.12 : 0.06,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            borderRadius: BorderRadius.circular(20),
            child: TextField(
              controller: _searchController,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 16),
              decoration: InputDecoration(
                icon: Icon(Icons.search, color: Theme.of(context).iconTheme.color),
                hintText: 'Search songs, artists, local files...',
                hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4)),
                border: InputBorder.none,
                suffixIcon: _searchController.text.isNotEmpty
                    ? GestureDetector(
                        onTap: () => _searchController.clear(),
                        child: Icon(Icons.clear, color: Theme.of(context).iconTheme.color),
                      )
                    : null,
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Sort Filters Row
          Row(
            children: [
              Text(
                'Sort by:',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 14),
              ),
              const SizedBox(width: 12),
              _buildSortButton('Title', 'title'),
              const SizedBox(width: 8),
              _buildSortButton('Artist', 'artist'),
            ],
          ),

          const SizedBox(height: 20),

          // Search Results / All Songs
          Expanded(
            child: _filteredTracks.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off_rounded, size: 64, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24)),
                        const SizedBox(height: 16),
                        Text(
                          'No songs found matching your search',
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 16),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: _filteredTracks.length,
                    itemBuilder: (context, index) {
                      final track = _filteredTracks[index];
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
                            borderColor: isCurrent ? VinandiTheme.teal : Colors.white10,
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
                                          color: isCurrent ? VinandiTheme.teal : Theme.of(context).colorScheme.onSurface,
                                          fontSize: 15,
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
                                          fontSize: 12,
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
                                    size: 18,
                                  )
                                else
                                  Icon(
                                    Icons.play_arrow_rounded,
                                    color: Theme.of(context).iconTheme.color?.withValues(alpha: 0.6),
                                    size: 18,
                                  ),
                                const SizedBox(width: 4),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSortButton(String label, String value) {
    final isSelected = _sortBy == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          _sortBy = value;
          _sortTracks();
        });
      },
      child: GlassContainer(
        blur: 10,
        opacity: isSelected ? 0.25 : (Theme.of(context).brightness == Brightness.dark ? 0.08 : 0.04),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        borderRadius: BorderRadius.circular(15),
        borderWidth: isSelected ? 1.2 : 1.0,
        borderColor: isSelected ? VinandiTheme.gold : Colors.white10,
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? VinandiTheme.gold : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
