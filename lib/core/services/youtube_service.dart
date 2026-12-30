import 'package:flutter/foundation.dart';
import '../models/track.dart';
import '../di/service_locator.dart';
import 'playlist_service.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import 'package:yt_music/client.dart';
import 'package:yt_music/modals/yt_config.dart';
import 'package:yt_music/ytmusic.dart';

class YouTubeStreamResult {
  final String url;
  final String mime;
  const YouTubeStreamResult({required this.url, required this.mime});
}

class MusicAlbum {
  final String id;
  final String title;
  final String artist;
  final String artUrl;
  final String subtitle;

  const MusicAlbum({
    required this.id,
    required this.title,
    required this.artist,
    required this.artUrl,
    required this.subtitle,
  });
}

class YouTubeService {
  // Keep your existing setup variables...

  /// Extracts the direct audio stream URL by targeting specific bypass clients
  Future<YouTubeStreamResult> getAudioStreamUrl(String videoId) async {
    final yt = YoutubeExplode();
    try {
      debugPrint('🎵 Fetching stream manifest for videoId: $videoId');

      // FIX: Force the extractor engine to present itself through clients
      // that do not heavily enforce PO-Tokens (Proof of Origin) on streaming chunks.
      final manifest = await yt.videos.streams.getManifest(
        videoId,
        ytClients: [
          YoutubeApiClient.android,
        ], // Explicit client profile override
      );

      // Extract your WebM/Opus stream types
      final webmStreams = manifest.audioOnly
          .where((s) => s.container.name.toLowerCase() == 'webm')
          .toList();

      final mp4Streams = manifest.audioOnly
          .where((s) => s.container.name.toLowerCase() == 'mp4')
          .toList();

      AudioOnlyStreamInfo? chosen;
      if (webmStreams.isNotEmpty) {
        chosen = webmStreams.reduce(
          (a, b) => a.bitrate.bitsPerSecond > b.bitrate.bitsPerSecond ? a : b,
        );
        debugPrint('🎵 Selected webm client stream @ ${chosen.bitrate}');
      } else if (mp4Streams.isNotEmpty) {
        chosen = mp4Streams.reduce(
          (a, b) => a.bitrate.bitsPerSecond > b.bitrate.bitsPerSecond ? a : b,
        );
      } else {
        chosen = manifest.audioOnly.withHighestBitrate();
      }

      final url = chosen.url.toString();
      return YouTubeStreamResult(
        url: url,
        mime: chosen.codec.mimeType.split(";").first,
      );
    } catch (e) {
      debugPrint('❌ YouTube Engine lookup failed for $videoId: $e');
      // FALLBACK WORKAROUND: If Android client fails, clear cache and try TV client profile
      try {
        final fallbackManifest = await yt.videos.streams.getManifest(
          videoId,
          ytClients: [YoutubeApiClient.tv],
        );
        final chosenFallback = fallbackManifest.audioOnly.withHighestBitrate();
        return YouTubeStreamResult(
          url: chosenFallback.url.toString(),
          mime: chosenFallback.codec.mimeType.split(";").first,
        );
      } catch (fallbackError) {
        debugPrint('❌ Critical Fallback also failed: $fallbackError');
        rethrow;
      }
    } finally {
      yt.close();
    }
  }

  Future<int?> durationFor(String videoId) async {
    final yt = YoutubeExplode();
    try {
      return (await yt.videos.get(videoId)).duration?.inMilliseconds;
    } finally {
      yt.close();
    }
  }

  List<MusicAlbum> collections(List sections) {
    final results = <MusicAlbum>[];
    for (final section in sections.whereType<Map>()) {
      for (final row in (section['contents'] as List? ?? []).whereType<Map>()) {
        final endpoint = row['endpoint'];
        final id = endpoint is Map ? endpoint['browseId'] : null;
        if (id is! String || row['title'] == null || row['videoId'] != null) {
          continue;
        }
        results.add(
          MusicAlbum(
            id: id,
            title: row['title'],
            artist: row['subtitle'] ?? '',
            artUrl: _bestThumbnailUrl(row['thumbnails'] ?? []),
            subtitle: row['type'] ?? '',
          ),
        );
      }
    }
    return results;
  }

  Future<List<MusicAlbum>> searchCollections(
    String query,
    String filter,
  ) async {
    final result = await (await _getYTMusic()).search(query, filter: filter);
    return collections(result['sections'] ?? []);
  }

  Future<List<MusicTrack>> musicSearch(String query) async {
    try {
      final data = await (await _getYTMusic()).search(query, filter: 'songs');
      final tracks = tracksFromMusicSections(data['sections'] ?? []);
      if (tracks.isNotEmpty) return tracks;
    } catch (e) {
      debugPrint('Catalog unavailable: $e');
    }
    return searchSongs(query);
  }

  Future<Map<String, dynamic>> openPage(Map<String, dynamic> endpoint) async {
    final music = await _getYTMusic();
    if (endpoint['browseId'] != 'FEmusic_moods_and_genres') {
      return music.browse(body: endpoint);
    }
    final raw = await music.sendRequest('browse', endpoint);
    final categories = <Map<String, dynamic>>[];
    void collect(dynamic part) {
      if (part is List) {
        part.forEach(collect);
      }
      if (part is Map) {
        final button = part['musicNavigationButtonRenderer'];
        if (button != null) {
          final target =
              button['clickCommand']?['browseEndpoint'] ??
              button['navigationEndpoint']?['browseEndpoint'];
          if (target != null) {
            categories.add({
              'title': button['buttonText']['runs'][0]['text'],
              'endpoint': target,
            });
          }
        } else {
          part.values.forEach(collect);
        }
      }
    }

    collect(raw);
    return {'categories': categories};
  }

  /// Searches YouTube for tracks matching the query and returns a list of MusicTrack objects.
  Future<List<MusicTrack>> searchSongs(String query) async {
    final yt = YoutubeExplode();
    try {
      final searchResults = await yt.search.search(query);
      final List<MusicTrack> tracks = [];
      for (final video in searchResults) {
        try {
          // Attempt to extract properties; this might fail for channels/playlists
          // if the search API returns mixed content.
          tracks.add(
            MusicTrack(
              id: video.id.value,
              durationMs: video.duration?.inMilliseconds,
              title: video.title,
              artist: video.author,
              url: video.url,
              artUrl: video.thumbnails.lowResUrl,
              isYouTube: true,
            ),
          );
        } catch (e) {
          debugPrint('⚠️ Skipping unsupported search result: $e');
        }
      }
      return tracks;
    } catch (e, st) {
      debugPrint('❌ YouTube search failed: $e\n$st');
      rethrow;
    } finally {
      yt.close();
    }
  }

  /// Fetches related/recommended songs for a given YouTube video ID.
  Future<List<MusicTrack>> getRecommendations(String videoId) async {
    final yt = YoutubeExplode();
    try {
      debugPrint('🎵 Fetching recommendations for: $videoId');
      final video = await yt.videos.get(videoId);
      final relatedVideos = await yt.videos.getRelatedVideos(video);
      if (relatedVideos == null) return [];

      final List<MusicTrack> tracks = [];
      for (final v in relatedVideos) {
        tracks.add(
          MusicTrack(
            id: v.id.value,
            durationMs: v.duration?.inMilliseconds,
            title: v.title,
            artist: v.author,
            url: v.url,
            artUrl: v.thumbnails.lowResUrl,
            isYouTube: true,
          ),
        );
      }
      return tracks;
    } catch (e) {
      debugPrint('❌ YouTube recommendations lookup failed: $e');
      return [];
    } finally {
      yt.close();
    }
  }

  /// Fetches the latest music releases via a curated search query.
  Future<List<MusicTrack>> getLatestReleases() async {
    return _searchMusicTracks(
      'new music releases latest songs',
      fallbackQuery: 'latest new songs audio release',
    );
  }

  /// Fetches popular albums from YouTube Music.
  Future<List<MusicAlbum>> getPopularAlbums() async {
    try {
      final ytMusic = await _getYTMusic();
      final result = await ytMusic.search('popular albums', filter: 'albums');
      final sections = result['sections'] as List<dynamic>? ?? [];
      final albums = <MusicAlbum>[];

      for (final section in sections) {
        final contents = section['contents'] as List<dynamic>? ?? [];
        for (final item in contents) {
          if (item is! Map) continue;
          final title = item['title'] as String? ?? '';
          if (title.isEmpty) continue;

          final endpoint = item['endpoint'];
          final browseId = endpoint is Map
              ? endpoint['browseId'] as String?
              : null;
          final thumbnails = item['thumbnails'] as List<dynamic>? ?? [];
          final artists = item['artists'] as List<dynamic>? ?? [];
          final artist = artists.isNotEmpty && artists.first is Map
              ? (artists.first['name'] as String? ?? 'Various Artists')
              : _artistFromSubtitle(item['subtitle'] as String?);

          albums.add(
            MusicAlbum(
              id: browseId ?? title,
              title: title,
              artist: artist,
              artUrl: _bestThumbnailUrl(thumbnails),
              subtitle: item['subtitle'] as String? ?? 'Album',
            ),
          );
        }
      }

      return albums.take(12).toList();
    } catch (e, st) {
      debugPrint('âŒ YouTube Music popular albums failed: $e\n$st');
      return [];
    }
  }

  /// Fetches popular trending songs as a fallback
  Future<List<MusicTrack>> getTrendingSongs() async {
    return _searchMusicTracks(
      'popular songs trending music',
      fallbackQuery: 'popular trending music hits audio',
    );
  }

  YTConfig? _ytConfig;

  Future<YTMusic> _getYTMusic() async {
    if (_ytConfig == null) {
      _ytConfig = await YTClient.getConfig();
      if (_ytConfig == null) {
        throw Exception("Failed to get YouTube Music config");
      }
    }
    return YTMusic(config: _ytConfig!);
  }

  /// Fetches the dynamic YouTube Music home feed (chips and sections).
  Future<Map<String, dynamic>> getHomeFeed() async {
    try {
      final ytMusic = await _getYTMusic();
      final feed = await ytMusic.browse();
      return feed;
    } catch (e, st) {
      debugPrint('❌ YouTube Music browse failed: $e\n$st');
      return {'chips': [], 'sections': []};
    }
  }

  /// Fetches the next page of the YouTube Music home feed.
  Future<Map<String, dynamic>> getHomeFeedContinuation(
    String continuation,
  ) async {
    try {
      final ytMusic = await _getYTMusic();
      final feed = await ytMusic.browseContinuation(
        additionalParams: continuation,
      );
      return feed;
    } catch (e, st) {
      debugPrint('❌ YouTube Music browse continuation failed: $e\n$st');
      return {'sections': []};
    }
  }

  Future<List<MusicTrack>> _searchMusicTracks(
    String query, {
    required String fallbackQuery,
  }) async {
    try {
      final ytMusic = await _getYTMusic();
      final result = await ytMusic.search(query, filter: 'songs');
      final tracks = tracksFromMusicSections(
        result['sections'] as List<dynamic>? ?? [],
      );
      if (tracks.isNotEmpty) return tracks.take(15).toList();
    } catch (e, st) {
      debugPrint(
        'âš ï¸ YouTube Music song search failed for "$query": $e\n$st',
      );
    }

    return searchSongs(fallbackQuery);
  }

  List<MusicTrack> tracksFromMusicSections(List<dynamic> sections) {
    final tracks = <MusicTrack>[];
    for (final section in sections) {
      if (section is! Map) continue;
      final contents = section['contents'] as List<dynamic>? ?? [];
      for (final item in contents) {
        if (item is! Map) continue;
        final videoId = item['videoId'] as String?;
        final title = item['title'] as String? ?? '';
        if (videoId == null || videoId.isEmpty || title.isEmpty) continue;

        final thumbnails = item['thumbnails'] as List<dynamic>? ?? [];
        final artists = item['artists'] as List<dynamic>? ?? [];
        final artist = artists.isNotEmpty && artists.first is Map
            ? (artists.first['name'] as String? ?? 'Unknown Artist')
            : _artistFromSubtitle(item['subtitle'] as String?);

        tracks.add(
          MusicTrack(
            id: videoId,
            album: item['album']?['name'],
            albumId: item['album']?['endpoint']?['browseId'],
            artistId: artists.isEmpty
                ? null
                : artists.first['endpoint']?['browseId'],
            title: title,
            artist: artist,
            url: 'https://youtube.com/watch?v=$videoId',
            artUrl: _bestThumbnailUrl(thumbnails),
            isYouTube: true,
          ),
        );
      }
    }
    return tracks;
  }

  String _bestThumbnailUrl(List<dynamic> thumbnails) {
    if (thumbnails.isEmpty) return '';
    final sorted = thumbnails.whereType<Map>().toList()
      ..sort((a, b) {
        final widthA = a['width'] as int? ?? 0;
        final widthB = b['width'] as int? ?? 0;
        return widthB.compareTo(widthA); // Descending (High to Low)
      });

    if (sorted.isEmpty) return '';

    final quality = getIt<PlaylistService>().thumbnailQualityNotifier.value
        .toLowerCase();
    String url;
    if (quality == 'low') {
      url = sorted.last['url'] as String? ?? '';
    } else if (quality == 'medium') {
      url = sorted[sorted.length ~/ 2]['url'] as String? ?? '';
    } else {
      url = sorted.first['url'] as String? ?? '';
    }

    return _upgradeThumbnailUrl(url, quality);
  }

  String _upgradeThumbnailUrl(String url, String quality) {
    if (url.isEmpty) return url;

    // Upgrades Google User Content / yt3.ggpht URLs
    // Matches patterns like =w60-h60, =w120-h120, etc. at the end of the URL
    final googleRegExp = RegExp(r'=w\d+-h\d+.*$');
    if (googleRegExp.hasMatch(url)) {
      String sizeParam;
      if (quality == 'low') {
        sizeParam = '=w120-h120';
      } else if (quality == 'medium') {
        sizeParam = '=w544-h544';
      } else {
        sizeParam = '=w720-h720';
      }
      return url.replaceFirst(googleRegExp, sizeParam);
    }

    // Matches patterns like =s60-c, =s120-c, etc. (GGpht / User Content avatar style)
    final googleAvatarRegExp = RegExp(r'=s\d+-c.*$');
    if (googleAvatarRegExp.hasMatch(url)) {
      String sizeParam;
      if (quality == 'low') {
        sizeParam = '=s120-c';
      } else if (quality == 'medium') {
        sizeParam = '=s544-c';
      } else {
        sizeParam = '=s720-c';
      }
      return url.replaceFirst(googleAvatarRegExp, sizeParam);
    }

    // Fallback: Check if it's a standard YouTube video thumbnail (e.g. hqdefault.jpg)
    if (url.contains('hqdefault.jpg')) {
      if (quality == 'high') {
        return url.replaceAll('hqdefault.jpg', 'maxresdefault.jpg');
      } else if (quality == 'medium') {
        return url.replaceAll('hqdefault.jpg', 'mqdefault.jpg');
      }
    }

    return url;
  }

  String _artistFromSubtitle(String? subtitle) {
    if (subtitle == null || subtitle.trim().isEmpty) return 'Unknown Artist';
    final normalized = subtitle.replaceAll(String.fromCharCode(0x2022), '|');
    final parts = normalized
        .split('|')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty && part.toLowerCase() != 'album')
        .toList();
    return parts.isNotEmpty ? parts.last : subtitle;
  }

  /// Fetches autocomplete search suggestions from YouTube Music.
  Future<List<Map<String, dynamic>>> getSearchSuggestions(String query) async {
    try {
      final ytMusic = await _getYTMusic();
      final suggestions = await ytMusic.getSearchSuggestions(query);
      return List<Map<String, dynamic>>.from(suggestions);
    } catch (e) {
      debugPrint('❌ YouTube Music suggestions lookup failed: $e');
      return [];
    }
  }

  /// Fetches a category chip's feed.
  Future<Map<String, dynamic>> getCategoryFeed(
    Map<String, dynamic> endpoint,
  ) async {
    try {
      final ytMusic = await _getYTMusic();
      final feed = await ytMusic.browse(body: endpoint);
      return Map<String, dynamic>.from(feed);
    } catch (e, st) {
      debugPrint('❌ YouTube Music browse category failed: $e\n$st');
      return {'sections': []};
    }
  }
}
