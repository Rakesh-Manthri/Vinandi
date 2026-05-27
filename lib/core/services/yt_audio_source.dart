// ignore_for_file: experimental_member_use

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// Streams YouTube audio bytes through just_audio's internal pipeline.
class YouTubeAudioSource extends StreamAudioSource {
  final String videoId;

  /// Supported values: high, medium, low.
  final String quality;

  // Keep the HTTP client alive while just_audio consumes the byte stream.
  final YoutubeExplode _yt;

  YouTubeAudioSource({
    required this.videoId,
    this.quality = 'high',
    super.tag,
  }) : _yt = YoutubeExplode();

  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    try {
      debugPrint('[YTAudioSource] Fetching manifest for $videoId');
      final manifest = await _yt.videos.streams.getManifest(
        videoId,
        requireWatchPage: true,
        ytClients: [YoutubeApiClient.androidVr],
      );

      // youtube_explode_dart sorts highest bitrate first.
      final sorted = manifest.audioOnly.sortByBitrate().toList();

      debugPrint('[YTAudioSource] Available streams (${sorted.length}):');
      for (final streamInfo in sorted) {
        debugPrint(
          '   bitrate: ${streamInfo.bitrate.kiloBitsPerSecond}kbps, '
          'codec: ${streamInfo.codec.mimeType}',
        );
      }

      final audioStream = _selectStreamForQuality(sorted, quality);
      if (audioStream == null) {
        throw Exception('No audio stream available for video $videoId');
      }

      debugPrint(
        '[YTAudioSource] Quality "$quality" selected '
        '${audioStream.bitrate.kiloBitsPerSecond}kbps',
      );

      start ??= 0;
      end ??= audioStream.isThrottled
          ? (start + 10379935)
          : audioStream.size.totalBytes;
      if (end > audioStream.size.totalBytes) {
        end = audioStream.size.totalBytes;
      }

      debugPrint(
        '[YTAudioSource] Streaming bytes $start-$end / '
        '${audioStream.size.totalBytes} '
        '(throttled: ${audioStream.isThrottled}, '
        'codec: ${audioStream.codec.mimeType})',
      );

      final stream = _yt.videos.streams.get(audioStream, start, end);

      return StreamAudioResponse(
        sourceLength: audioStream.size.totalBytes,
        contentLength: end - start,
        offset: start,
        stream: stream,
        contentType: audioStream.codec.mimeType,
      );
    } catch (e) {
      debugPrint('[YTAudioSource] Failed: $e');
      rethrow;
    }
  }

  AudioOnlyStreamInfo? _selectStreamForQuality(
    List<AudioOnlyStreamInfo> streams,
    String rawQuality,
  ) {
    if (streams.isEmpty) return null;

    switch (rawQuality.toLowerCase().trim()) {
      case 'low':
        return streams.last;
      case 'medium':
        return streams[(streams.length - 1) ~/ 2];
      case 'high':
      default:
        return streams.first;
    }
  }
}
