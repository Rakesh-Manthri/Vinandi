import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/track.dart';

class PlaylistService {
  static const List<String> qualityOptions = ['High', 'Medium', 'Low'];

  late final Box _favoritesBox;
  late final Box _playlistsBox;
  late final Box _settingsBox;
  late final Box _historyBox;
  late final Box _searchHistoryBox;

  // Reactively notify UI on change
  final ValueNotifier<List<MusicTrack>> favoritesNotifier =
      ValueNotifier<List<MusicTrack>>([]);
  final ValueNotifier<Map<String, List<MusicTrack>>> playlistsNotifier =
      ValueNotifier<Map<String, List<MusicTrack>>>({});
  final ValueNotifier<List<MusicTrack>> historyNotifier =
      ValueNotifier<List<MusicTrack>>([]);
  final ValueNotifier<bool> autoplayNotifier = ValueNotifier<bool>(true);

  // Quality Settings ('High', 'Medium', 'Low')
  final ValueNotifier<String> audioQualityNotifier = ValueNotifier<String>(
    'High',
  );
  final ValueNotifier<String> thumbnailQualityNotifier = ValueNotifier<String>(
    'High',
  );

  // Equalizer & Loudness Settings
  final ValueNotifier<bool> equalizerEnabledNotifier = ValueNotifier<bool>(
    false,
  );
  final ValueNotifier<bool> loudnessEnabledNotifier = ValueNotifier<bool>(
    false,
  );
  final ValueNotifier<double> loudnessGainNotifier = ValueNotifier<double>(0.0);
  final ValueNotifier<List<double>> equalizerBandsNotifier =
      ValueNotifier<List<double>>([]);
  final ValueNotifier<String> equalizerPresetNotifier = ValueNotifier<String>(
    'Regular',
  );

  final meshSpeed = ValueNotifier<double>(1);
  final crossfade = ValueNotifier<bool>(false);
  void setMeshSpeed(double value) {
    meshSpeed.value = value;
    _settingsBox.put('meshSpeed', value);
  }

  void setCrossfade(bool value) {
    crossfade.value = value;
    _settingsBox.put('crossfade', value);
  }

  Future<void> init() async {
    _favoritesBox = await Hive.openBox('FAVOURITES');
    _playlistsBox = await Hive.openBox('LIBRARY');
    _settingsBox = await Hive.openBox('SETTINGS');
    _historyBox = await Hive.openBox('HISTORY');
    _searchHistoryBox = await Hive.openBox('SEARCH_HISTORY');

    meshSpeed.value = _settingsBox.get('meshSpeed', defaultValue: 1.0);
    crossfade.value = _settingsBox.get('crossfade', defaultValue: false);
    _loadFavorites();
    _loadPlaylists();
    _loadHistory();
    autoplayNotifier.value =
        _settingsBox.get('autoplay', defaultValue: true) as bool;
    audioQualityNotifier.value = _normalizeQuality(
      _settingsBox.get('audioQuality', defaultValue: 'High'),
    );
    thumbnailQualityNotifier.value = _normalizeQuality(
      _settingsBox.get('thumbnailQuality', defaultValue: 'High'),
    );
    equalizerEnabledNotifier.value =
        _settingsBox.get('equalizerEnabled', defaultValue: false) as bool;
    loudnessEnabledNotifier.value =
        _settingsBox.get('loudnessEnabled', defaultValue: false) as bool;
    loudnessGainNotifier.value =
        (_settingsBox.get('loudnessGain', defaultValue: 0.0) as num).toDouble();
    equalizerBandsNotifier.value = List<double>.from(
      (_settingsBox.get('equalizerBands', defaultValue: <double>[]) as List)
          .map((e) => (e as num).toDouble()),
    );
    equalizerPresetNotifier.value =
        _settingsBox.get('equalizerPreset', defaultValue: 'Regular') as String;

    // Listen to Hive events to reactively sync ValueNotifiers
    _favoritesBox.listenable().addListener(() {
      _loadFavorites();
    });

    _playlistsBox.listenable().addListener(() {
      _loadPlaylists();
    });

    _historyBox.listenable().addListener(() {
      _loadHistory();
    });
  }

  Future<void> setAutoplay(bool value) async {
    autoplayNotifier.value = value;
    await _settingsBox.put('autoplay', value);
    debugPrint('🎵 Autoplay setting updated to $value');
  }

  Future<void> setAudioQuality(String value) async {
    final normalized = _normalizeQuality(value);
    audioQualityNotifier.value = normalized;
    await _settingsBox.put('audioQuality', normalized);
    debugPrint('🎵 Audio Quality updated to $value');
  }

  Future<void> setThumbnailQuality(String value) async {
    final normalized = _normalizeQuality(value);
    thumbnailQualityNotifier.value = normalized;
    await _settingsBox.put('thumbnailQuality', normalized);
    debugPrint('🎵 Thumbnail Quality updated to $value');
  }

  Future<void> setEqualizerEnabled(bool value) async {
    equalizerEnabledNotifier.value = value;
    await _settingsBox.put('equalizerEnabled', value);
  }

  Future<void> setLoudnessEnabled(bool value) async {
    loudnessEnabledNotifier.value = value;
    await _settingsBox.put('loudnessEnabled', value);
  }

  Future<void> setLoudnessGain(double value) async {
    loudnessGainNotifier.value = value;
    await _settingsBox.put('loudnessGain', value);
  }

  Future<void> setEqualizerBands(List<double> bands) async {
    equalizerBandsNotifier.value = bands;
    await _settingsBox.put('equalizerBands', bands);
  }

  Future<void> setEqualizerPreset(String presetName) async {
    equalizerPresetNotifier.value = presetName;
    await _settingsBox.put('equalizerPreset', presetName);
  }

  Future<void> setEqualizerBandGain(int index, double gain) async {
    final list = List<double>.from(equalizerBandsNotifier.value);
    while (list.length <= index) {
      list.add(0.0);
    }
    list[index] = gain;
    equalizerBandsNotifier.value = list;
    await _settingsBox.put('equalizerBands', list);
    await setEqualizerPreset('Custom');
  }

  String _normalizeQuality(Object? value) {
    final raw = value?.toString().trim().toLowerCase();
    for (final option in qualityOptions) {
      if (option.toLowerCase() == raw) return option;
    }
    return qualityOptions.first;
  }

  // --- Favorites Management ---

  void _loadFavorites() {
    try {
      final List<MusicTrack> tracks = _favoritesBox.values
          .map(
            (item) =>
                MusicTrack.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList();
      favoritesNotifier.value = tracks;
    } catch (e) {
      debugPrint('Error loading favorites from Hive: $e');
      favoritesNotifier.value = [];
    }
  }

  bool isFavorite(MusicTrack track) {
    return _favoritesBox.containsKey(track.id);
  }

  Future<void> toggleFavorite(MusicTrack track) async {
    if (isFavorite(track)) {
      await _favoritesBox.delete(track.id);
      debugPrint('🎵 Removed "${track.title}" from favorites (Hive)');
    } else {
      await _favoritesBox.put(track.id, track.toJson());
      debugPrint('🎵 Added "${track.title}" to favorites (Hive)');
    }
  }

  // --- Playlists Management ---

  void _loadPlaylists() {
    try {
      final Map<String, List<MusicTrack>> loadedPlaylists = {};

      _playlistsBox.toMap().forEach((name, data) {
        if (data is Map) {
          final songsList = data['songs'] as List? ?? [];
          loadedPlaylists[name as String] = songsList
              .map(
                (item) =>
                    MusicTrack.fromJson(Map<String, dynamic>.from(item as Map)),
              )
              .toList();
        }
      });

      playlistsNotifier.value = loadedPlaylists;
    } catch (e) {
      debugPrint('Error loading playlists from Hive: $e');
      playlistsNotifier.value = {};
    }
  }

  Future<void> createPlaylist(String name) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return;

    if (_playlistsBox.containsKey(trimmedName)) return; // Already exists

    await _playlistsBox.put(trimmedName, {
      'title': trimmedName,
      'songs': [],
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    });
    debugPrint('🎵 Playlist "$trimmedName" created (Hive)');
  }

  Future<void> saveQueue(String name, Iterable<MusicTrack> tracks) async {
    final key = name.trim();
    if (key.isEmpty || _playlistsBox.containsKey(key)) {
      throw const FormatException('Choose a new playlist name');
    }
    final seen = <String>{};
    final songs = [
      for (final track in tracks)
        if (seen.add(track.id)) track.toJson(),
    ];
    if (songs.isEmpty) throw const FormatException('Queue is empty');
    await _playlistsBox.put(key, {
      'title': key,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
      'songs': songs,
    });
  }

  Future<void> deletePlaylist(String name) async {
    await _playlistsBox.delete(name);
    debugPrint('🎵 Playlist "$name" deleted (Hive)');
  }

  Future<void> addTrackToPlaylist(String playlistName, MusicTrack track) async {
    final playlistData = _playlistsBox.get(playlistName);
    if (playlistData == null || playlistData is! Map) return;

    final songsList = List.from(playlistData['songs'] as List? ?? []);
    // Avoid duplicates
    if (songsList.any((item) => item['id'] == track.id)) return;

    songsList.add(track.toJson());
    await _playlistsBox.put(playlistName, {
      ...Map<String, dynamic>.from(playlistData),
      'songs': songsList,
    });
    debugPrint(
      '🎵 Track "${track.title}" added to playlist "$playlistName" (Hive)',
    );
  }

  Future<void> removeTrackFromPlaylist(
    String playlistName,
    MusicTrack track,
  ) async {
    final playlistData = _playlistsBox.get(playlistName);
    if (playlistData == null || playlistData is! Map) return;

    final songsList = List.from(playlistData['songs'] as List? ?? []);
    songsList.removeWhere((item) => item['id'] == track.id);

    await _playlistsBox.put(playlistName, {
      ...Map<String, dynamic>.from(playlistData),
      'songs': songsList,
    });
    debugPrint(
      '🎵 Track "${track.title}" removed from playlist "$playlistName" (Hive)',
    );
  }

  // --- History Management ---

  void _loadHistory() {
    historyNotifier.value = getFullHistory();
  }

  Future<void> logPlayedTrack(MusicTrack track) async {
    final existingData = _historyBox.get(track.id);
    int playCount = 1;

    if (existingData != null && existingData is Map) {
      playCount = (existingData['playCount'] as int? ?? 0) + 1;
    }

    await _historyBox.put(track.id, {
      'track': track.toJson(),
      'lastPlayed': DateTime.now().millisecondsSinceEpoch,
      'playCount': playCount,
    });
    debugPrint(
      '🎵 Track "${track.title}" logged to history. Play count: $playCount',
    );
  }

  Future<void> removeTrackFromHistory(MusicTrack track) async {
    await _historyBox.delete(track.id);
    debugPrint('🎵 Track "${track.title}" removed from history (Hive)');
  }

  Future<void> clearHistory() async {
    await _historyBox.clear();
    debugPrint('🎵 History cleared (Hive)');
  }

  List<MusicTrack> getKeepListening() {
    try {
      final items = _historyBox.values.whereType<Map>().toList();
      items.sort((a, b) {
        final timeA = a['lastPlayed'] as int? ?? 0;
        final timeB = b['lastPlayed'] as int? ?? 0;
        return timeB.compareTo(timeA); // Descending
      });
      return items
          .map(
            (item) => MusicTrack.fromJson(
              Map<String, dynamic>.from(item['track'] as Map),
            ),
          )
          .take(20) // Limit to top 20 recent
          .toList();
    } catch (e) {
      debugPrint('Error getting Keep Listening: $e');
      return [];
    }
  }

  List<MusicTrack> getFullHistory() {
    try {
      final items = _historyBox.values.whereType<Map>().toList();
      items.sort((a, b) {
        final timeA = a['lastPlayed'] as int? ?? 0;
        final timeB = b['lastPlayed'] as int? ?? 0;
        return timeB.compareTo(timeA); // Descending
      });
      return items
          .map(
            (item) => MusicTrack.fromJson(
              Map<String, dynamic>.from(item['track'] as Map),
            ),
          )
          .toList();
    } catch (e) {
      debugPrint('Error getting full history: $e');
      return [];
    }
  }

  List<MusicTrack> getQuickPicks() {
    try {
      final items = _historyBox.values.whereType<Map>().toList();
      items.sort((a, b) {
        final countA = a['playCount'] as int? ?? 0;
        final countB = b['playCount'] as int? ?? 0;
        return countB.compareTo(countA); // Descending by playCount
      });
      final tracks = items
          .map(
            (item) => MusicTrack.fromJson(
              Map<String, dynamic>.from(item['track'] as Map),
            ),
          )
          .take(30)
          .toList();
      tracks.shuffle(); // Shuffle for variety
      return tracks.take(20).toList();
    } catch (e) {
      debugPrint('Error getting Quick Picks: $e');
      return [];
    }
  }

  // --- Search History Management ---

  List<Map<String, dynamic>> getSearchHistory({String? filter}) {
    try {
      final values = _searchHistoryBox.values.cast<String>().toList();
      final filtered = filter == null || filter.trim().isEmpty
          ? values
          : values
                .where((el) => el.toLowerCase().contains(filter.toLowerCase()))
                .toList();
      // Reverse to show the most recent first
      return filtered.reversed
          .map((el) => {'type': 'TEXT', 'query': el, 'isHistory': true})
          .toList();
    } catch (e) {
      debugPrint('Error getting search history from Hive: $e');
      return [];
    }
  }

  Future<void> addSearchQuery(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final lower = trimmed.toLowerCase();
    await _searchHistoryBox.delete(lower);
    await _searchHistoryBox.put(lower, trimmed);
    debugPrint('🎵 Search query logged to history: $trimmed');
  }

  Future<void> clearSearchHistory() async {
    await _searchHistoryBox.clear();
    debugPrint('🎵 Search history cleared');
  }

  List<MusicTrack> getForgottenFavorites() {
    try {
      final items = _historyBox.values.whereType<Map>().toList();
      if (items.length < 4) {
        return []; // Require some history to construct favorites
      }

      // Sort by play count descending
      items.sort((a, b) {
        final countA = a['playCount'] as int? ?? 0;
        final countB = b['playCount'] as int? ?? 0;
        return countB.compareTo(countA);
      });

      // Take the top 50% most played tracks
      final topHalf = items.take((items.length / 2).ceil()).toList();

      // Sort that subset by lastPlayed timestamp ascending (oldest first)
      topHalf.sort((a, b) {
        final timeA = a['lastPlayed'] as int? ?? 0;
        final timeB = b['lastPlayed'] as int? ?? 0;
        return timeA.compareTo(timeB);
      });

      return topHalf
          .map(
            (item) => MusicTrack.fromJson(
              Map<String, dynamic>.from(item['track'] as Map),
            ),
          )
          .take(20)
          .toList();
    } catch (e) {
      debugPrint('Error getting Forgotten Favorites: $e');
      return [];
    }
  }
}
