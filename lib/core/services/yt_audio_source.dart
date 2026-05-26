// ignore_for_file: experimental_member_use

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// A [StreamAudioSource] that fetches and streams YouTube audio bytes directly
/// through just_audio's internal pipeline — bypassing ExoPlayer's HTTP client
/// entirely, so YouTube's 403/bot-detection is avoided.
///
/// Mirrors the approach used by gyawun_music's YouTubeAudioSource.
class YouTubeAudioSource extends StreamAudioSource {
  final String videoId;

  /// 'high' → highest bitrate; 'low' → lowest bitrate
  final String quality;

  // Kept as a class field so the HTTP client stays alive while the stream
  // is being consumed by just_audio. Closing it in a finally block would
  // kill the stream before just_audio finishes reading it, causing:
  // "HttpException: No content even though contentLength was specified"
  final YoutubeExplode _yt;

  YouTubeAudioSource({
    required this.videoId,
    this.quality = 'high',
    super.tag,
  }) : _yt = YoutubeExplode();

  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    try {
      debugPrint('🎵 [YTAudioSource] Fetching manifest for $videoId');
      final manifest = await _yt.videos.streams.getManifest(
        videoId,
        requireWatchPage: true,
        ytClients: [YoutubeApiClient.androidVr],
      );

      // Sort by bitrate — first = highest, last = lowest
      final sorted = manifest.audioOnly.sortByBitrate();
      final audioStream = quality == 'high'
          ? sorted.firstOrNull
          : sorted.lastOrNull;

      if (audioStream == null) {
        throw Exception('No audio stream available for video $videoId');
      }

      start ??= 0;
      end ??= (audioStream.isThrottled
          ? (end ?? (start + 10379935))
          : audioStream.size.totalBytes);
      if (end > audioStream.size.totalBytes) {
        end = audioStream.size.totalBytes;
      }

      debugPrint(
        '🎵 [YTAudioSource] Streaming bytes $start–$end / ${audioStream.size.totalBytes} '
        '(throttled: ${audioStream.isThrottled}, codec: ${audioStream.codec.mimeType})',
      );

      // get() streams the specific byte range requested by just_audio,
      // which allows seeking and prevents fetching unnecessary bytes.
      final stream = _yt.videos.streams.get(audioStream, start, end);

      return StreamAudioResponse(
        sourceLength: audioStream.size.totalBytes,
        contentLength: end - start,
        offset: start,
        stream: stream,
        contentType: audioStream.codec.mimeType,
      );
    } catch (e) {
      debugPrint('❌ [YTAudioSource] Failed: $e');
      rethrow;
    }
    // NOTE: _yt is intentionally NOT closed here — closing it would dispose
    // the underlying HTTP client and kill the stream mid-read.
    // It will be garbage collected when this object is disposed.
  }
}
