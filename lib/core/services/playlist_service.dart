import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/track.dart';

class PlaylistService {
  static const List<String> qualityOptions = ['High', 'Medium', 'Low'];

  late final Box _favoritesBox;
  late final Box _playlistsBox;
  late final Box _settingsBox;
  late final Box _historyBox;

  // Reactively notify UI on change
  final ValueNotifier<List<MusicTrack>> favoritesNotifier = ValueNotifier<List<MusicTrack>>([]);
  final ValueNotifier<Map<String, List<MusicTrack>>> playlistsNotifier = ValueNotifier<Map<String, List<MusicTrack>>>( {});
  final ValueNotifier<List<MusicTrack>> historyNotifier = ValueNotifier<List<MusicTrack>>([]);
  final ValueNotifier<bool> autoplayNotifier = ValueNotifier<bool>(true);

  // Quality Settings ('High', 'Medium', 'Low')
  final ValueNotifier<String> audioQualityNotifier = ValueNotifier<String>('High');
  final ValueNotifier<String> thumbnailQualityNotifier = ValueNotifier<String>('High');

  Future<void> init() async {
    _favoritesBox = await Hive.openBox('FAVOURITES');
    _playlistsBox = await Hive.openBox('LIBRARY');
    _settingsBox = await Hive.openBox('SETTINGS');
    _historyBox = await Hive.openBox('HISTORY');

    _loadFavorites();
    _loadPlaylists();
    _loadHistory();
    autoplayNotifier.value = _settingsBox.get('autoplay', defaultValue: true) as bool;
    audioQualityNotifier.value = _normalizeQuality(
      _settingsBox.get('audioQuality', defaultValue: 'High'),
    );
    thumbnailQualityNotifier.value = _normalizeQuality(
      _settingsBox.get('thumbnailQuality', defaultValue: 'High'),
    );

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
          .map((item) => MusicTrack.fromJson(Map<String, dynamic>.from(item as Map)))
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
              .map((item) => MusicTrack.fromJson(Map<String, dynamic>.from(item as Map)))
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
    debugPrint('🎵 Track "${track.title}" added to playlist "$playlistName" (Hive)');
  }

  Future<void> removeTrackFromPlaylist(String playlistName, MusicTrack track) async {
    final playlistData = _playlistsBox.get(playlistName);
    if (playlistData == null || playlistData is! Map) return;

    final songsList = List.from(playlistData['songs'] as List? ?? []);
    songsList.removeWhere((item) => item['id'] == track.id);

    await _playlistsBox.put(playlistName, {
      ...Map<String, dynamic>.from(playlistData),
      'songs': songsList,
    });
    debugPrint('🎵 Track "${track.title}" removed from playlist "$playlistName" (Hive)');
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
    debugPrint('🎵 Track "${track.title}" logged to history. Play count: $playCount');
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
          .map((item) => MusicTrack.fromJson(Map<String, dynamic>.from(item['track'] as Map)))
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
          .map((item) => MusicTrack.fromJson(Map<String, dynamic>.from(item['track'] as Map)))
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
          .map((item) => MusicTrack.fromJson(Map<String, dynamic>.from(item['track'] as Map)))
          .take(30)
          .toList();
      tracks.shuffle(); // Shuffle for variety
      return tracks.take(20).toList();
    } catch (e) {
      debugPrint('Error getting Quick Picks: $e');
      return [];
    }
  }
}
