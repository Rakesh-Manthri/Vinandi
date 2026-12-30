import 'package:flutter/material.dart';
import 'catalog.dart';
import '../../core/services/music_provider.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import '../../core/widgets/artwork.dart';
import '../../core/widgets/saavn_link.dart';
import '../../core/models/track.dart';
import '../../core/services/youtube_service.dart';
import '../../core/services/playlist_service.dart';
import '../../core/widgets/track_context_menu.dart';
import '../../core/di/service_locator.dart';

class SearchTab extends StatefulWidget {
  final Function(MusicTrack track) onPlayTrack;
  final MusicTrack? currentTrack;

  const SearchTab({super.key, required this.onPlayTrack, this.currentTrack});

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  final TextEditingController _searchController = TextEditingController();
  final SuggestionsController<Map<String, dynamic>> _suggestionsController =
      SuggestionsController();
  final FocusNode _focusNode = FocusNode();
  final _playlistService = getIt<PlaylistService>();

  bool _isLoading = false;
  String filter = 'songs';
  String _submitted = '';
  int request = 0;
  List<MusicAlbum> pages = [];
  List<MusicTrack> _tracks = [];
  String _errorMessage = '';

  @override
  void dispose() {
    _searchController.dispose();
    _suggestionsController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _reset() {
    request++;
    _submitted = '';
    pages = [];
    _tracks = [];
    _isLoading = false;
    _errorMessage = '';
  }

  Future<void> _performSearch() async {
    final query = _searchController.text.trim();
    _focusNode.unfocus();
    setState(_reset);
    if (query.isEmpty) return;
    final token = request;
    final category = filter;
    _submitted = query;
    _isLoading = true;
    try {
      // History storage limits must never block a search.
      if (query.length <= 60) await _playlistService.addSearchQuery(query);
      if (!mounted || token != request) return;
      if (category == 'songs' || category == 'local') {
        final tracks = await providerFor(
          category == 'local' ? 'local' : 'youtube',
        ).search(query);
        if (!mounted || token != request) return;
        _tracks = tracks;
      } else {
        final result = await getIt<YouTubeService>().searchCollections(query, category);
        if (!mounted || token != request) return;
        pages = result;
      }
    } catch (_) {
      if (!mounted || token != request) return;
      _errorMessage = category == 'local'
          ? 'Could not read your library'
          : 'Could not reach YouTube Music';
    } finally {
      if (mounted && token == request) setState(() => _isLoading = false);
    }
  }

  Future<List<Map<String, dynamic>>> _getSuggestions(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty || filter == 'local') {
      return _playlistService.getSearchHistory(filter: trimmed).take(8).toList();
    }
    try {
      final ytService = getIt<YouTubeService>();
      final suggestions = await ytService.getSearchSuggestions(trimmed);

      // Also get local history matching the query
      final history = _playlistService.getSearchHistory(filter: trimmed);

      // Combine them: history first, then online suggestions, avoiding duplicates
      final combined = <Map<String, dynamic>>[];
      final addedQueries = <String>{};

      for (final item in history) {
        final q = item['query'] as String;
        if (!addedQueries.contains(q.toLowerCase())) {
          combined.add(item);
          addedQueries.add(q.toLowerCase());
        }
      }

      for (final item in suggestions) {
        final type = item['type'] as String?;
        if (type == 'TEXT') {
          final q = item['query'] as String? ?? '';
          if (q.isNotEmpty && !addedQueries.contains(q.toLowerCase())) {
            combined.add(item);
            addedQueries.add(q.toLowerCase());
          }
        } else {
          // Song or other entity suggestions from YTMusic
          combined.add(item);
        }
      }
      return combined;
    } catch (e) {
      debugPrint('Error getting search suggestions: $e');
      return _playlistService.getSearchHistory(filter: trimmed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final compact = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!compact) ...[
            Row(
              children: [
                Expanded(child: Text('Search', style: Theme.of(context).textTheme.headlineMedium)),
                TextButton.icon(
                  icon: const Icon(Icons.tune_rounded),
                  label: const Text('Genres & moods'),
                  onPressed: () => openCatalog(context, 'Genres & moods', {
                    'browseId': 'FEmusic_moods_and_genres',
                  }),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          TypeAheadField<Map<String, dynamic>>(
            focusNode: _focusNode,
            controller: _searchController,
            suggestionsController: _suggestionsController,
            suggestionsCallback: _getSuggestions,
            debounceDuration: const Duration(milliseconds: 350),
            hideOnEmpty: true,
            builder: (context, controller, focusNode) => TextField(
              focusNode: focusNode,
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _performSearch(),
              onChanged: (_) {
                if (_submitted.isNotEmpty || _isLoading) setState(_reset);
              },
              decoration: InputDecoration(
                filled: true,
                fillColor: colors.surfaceContainerHigh,
                border: OutlineInputBorder(
                  borderSide: BorderSide.none,
                  borderRadius: BorderRadius.circular(18),
                ),
                prefixIcon: IconButton(
                  tooltip: 'Search',
                  onPressed: _performSearch,
                  icon: const Icon(Icons.search_rounded),
                ),
                hintText: filter == 'local' ? 'Search saved music' : 'Search YouTube Music',
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (_, value, _) => value.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            controller.clear();
                            setState(_reset);
                            focusNode.requestFocus();
                          },
                        ),
                ),
              ),
            ),
            itemBuilder: (context, item) {
              final artists = item['artists'] as List?;
              final name = artists?.firstOrNull?['name'] as String?;
              return ListTile(
                leading: Icon(item['isHistory'] == true ? Icons.history : Icons.search),
                title: Text(item['query'] ?? item['title'] ?? '', maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                subtitle: name == null ? null : Text(name, maxLines: 1),
              );
            },
            onSelected: (item) {
              final id = item['videoId'] as String?;
              if (filter == 'songs' && id != null && id.isNotEmpty) {
                _focusNode.unfocus();
                widget.onPlayTrack(MusicTrack(
                  id: id,
                  title: item['title'] ?? '',
                  artist: (item['artists'] as List?)?.firstOrNull?['name'] ?? 'Unknown artist',
                  url: 'https://youtube.com/watch?v=$id',
                  artUrl: (item['thumbnails'] as List?)?.firstOrNull?['url'] ?? '',
                  isYouTube: true,
                ));
              } else {
                _searchController.text = item['query'] ?? item['title'] ?? '';
                _performSearch();
              }
            },
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              spacing: 8,
              children: [
                for (final option in const ['songs', 'local', 'albums', 'artists', 'playlists'])
                  ChoiceChip(
                    label: Text(option == 'local' ? 'Offline' :
                        option[0].toUpperCase() + option.substring(1)),
                    selected: option == filter,
                    showCheckmark: false,
                    onSelected: (_) {
                      filter = option;
                      _performSearch();
                    },
                  ),
              ],
            ),
          ),
          Expanded(child: _results()),
        ],
      ),
    );
  }

  Widget _results() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_submitted.isEmpty) {
      final recent = _playlistService.getSearchHistory().take(8).toList();
      return ListView(
        children: [
          if (recent.isEmpty)
            ListTile(
              leading: Icon(filter == 'local' ? Icons.offline_pin_outlined : Icons.search),
              title: Text(filter == 'local'
                  ? 'Search downloads, imports and saved device tracks'
                  : 'Find a song, album, artist or playlist'),
            )
          else ...[
            ListTile(
              title: const Text('Recent searches'),
              trailing: TextButton(
                onPressed: () async {
                  await _playlistService.clearSearchHistory();
                  if (mounted) setState(() {});
                },
                child: const Text('Clear all'),
              ),
            ),
            for (final item in recent)
              ListTile(
                leading: const Icon(Icons.history_rounded),
                title: Text(item['query'], maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () {
                  _searchController.text = item['query'];
                  _performSearch();
                },
              ),
          ],
        ],
      );
    }
    if (_errorMessage.isNotEmpty || (_tracks.isEmpty && pages.isEmpty)) {
      return ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.search_off),
            title: Text(_errorMessage.isEmpty ? 'No matches for “$_submitted”' : _errorMessage),
            trailing: _errorMessage.isEmpty ? null :
                TextButton(onPressed: _performSearch, child: const Text('Retry')),
          ),
          if (filter != 'local') _saavnTile(),
        ],
      );
    }
    final count = pages.length + _tracks.length;
    return ListView.builder(
      itemCount: count + (filter == 'local' ? 0 : 1),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemBuilder: (context, index) {
        if (index == count) return _saavnTile();
        if (pages.isNotEmpty) return collectionTile(context, pages[index]);
        final track = _tracks[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 4),
          leading: Artwork(track.artUrl, size: 48),
          selected: widget.currentTrack?.id == track.id,
          title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
          onTap: () => widget.onPlayTrack(track),
          trailing: IconButton(
            tooltip: 'Track options',
            icon: const Icon(Icons.more_vert_rounded),
            onPressed: () => showTrackContextMenu(context, track),
          ),
        );
      },
    );
  }

  Widget _saavnTile() => ListTile(
    leading: const Icon(Icons.open_in_new),
    title: const Text('Search JioSaavn'),
    subtitle: const Text('Opens the app or website'),
    onTap: () => openSaavn(context, _submitted),
  );
}
