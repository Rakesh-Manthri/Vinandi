import 'package:flutter/foundation.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class YouTubeStreamResult {
  final String url;
  const YouTubeStreamResult({required this.url});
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
        ytClient: YoutubeApiClient.android, // Explicit client profile override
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
      return YouTubeStreamResult(url: url);
    } catch (e, stack) {
      debugPrint('❌ YouTube Engine lookup failed for $videoId: $e');
      // FALLBACK WORKAROUND: If Android client fails, clear cache and try TV client profile
      try {
        final fallbackManifest = await yt.videos.streams.getManifest(
          videoId,
          ytClient: YoutubeApiClient.tv,
        );
        final chosenFallback = fallbackManifest.audioOnly.withHighestBitrate();
        return YouTubeStreamResult(url: chosenFallback.url.toString());
      } catch (fallbackError) {
        debugPrint('❌ Critical Fallback also failed: $fallbackError');
        rethrow;
      }
    } finally {
      yt.close();
    }
  }
}
