import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/track.dart';

class DownloadService {
  static const _downloadDir = '/storage/emulated/0/Download/Vinandi';

  /// Request MANAGE_EXTERNAL_STORAGE on Android 11+, or WRITE_EXTERNAL_STORAGE on older.
  Future<bool> requestPermission() async {
    if (!Platform.isAndroid) return true;

    // On Android 11+ (API 30+), we need MANAGE_EXTERNAL_STORAGE
    if (await Permission.manageExternalStorage.isGranted) return true;

    // Try MANAGE_EXTERNAL_STORAGE first (Android 11+)
    var status = await Permission.manageExternalStorage.request();
    if (status.isGranted) return true;

    // Fallback to legacy WRITE_EXTERNAL_STORAGE for older devices
    status = await Permission.storage.request();
    return status.isGranted;
  }

  Future<String> _getDownloadPath() async {
    final dir = Directory(_downloadDir);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir.path;
  }

  /// Triggers Android MediaScanner to index the file so it's visible in file managers.
  Future<void> _scanFile(String filePath) async {
    if (!Platform.isAndroid) return;
    try {
      // Send a media scan broadcast so the file appears in file managers & gallery apps
      await Process.run('am', [
        'broadcast',
        '-a', 'android.intent.action.MEDIA_SCANNER_SCAN_FILE',
        '-d', 'file://$filePath',
      ]);
      debugPrint('⬇️ [Download] MediaScanner triggered for: $filePath');
    } catch (e) {
      // Fallback: the file still exists, just might not be immediately visible
      debugPrint('⬇️ [Download] MediaScanner fallback (file still saved): $e');
    }
  }

  /// Extracts a YouTube video ID from a full URL.
  String _extractVideoId(String url) {
    try {
      final uri = Uri.parse(url);
      if (uri.host.contains('youtu.be')) {
        return uri.pathSegments.isNotEmpty ? uri.pathSegments.last : url;
      }
      final v = uri.queryParameters['v'];
      if (v != null && v.isNotEmpty) return v;
    } catch (_) {}
    return url;
  }

  Future<void> downloadTrack(MusicTrack track, {Function(double progress)? onProgress}) async {
    if (!track.isYouTube) throw Exception('Only YouTube tracks can be downloaded currently');

    final hasPermission = await requestPermission();
    if (!hasPermission) throw Exception('Storage permission denied. Please grant "All files access" in app settings.');

    final dirPath = await _getDownloadPath();

    final videoId = _extractVideoId(track.url);
    debugPrint('⬇️ [Download] Starting download for videoId: $videoId');
    debugPrint('⬇️ [Download] Track URL: ${track.url}');
    debugPrint('⬇️ [Download] Download path: $dirPath');

    // Use a fresh YoutubeExplode instance per download (matches working playback pattern)
    final yt = YoutubeExplode();
    try {
      debugPrint('⬇️ [Download] Fetching stream manifest...');
      final manifest = await yt.videos.streams.getManifest(
        videoId,
        requireWatchPage: true,
        ytClients: [YoutubeApiClient.androidVr],
      );

      final sorted = manifest.audioOnly.sortByBitrate().toList();
      debugPrint('⬇️ [Download] Found ${sorted.length} audio streams:');
      for (final s in sorted) {
        debugPrint('   ${s.bitrate.kiloBitsPerSecond}kbps - ${s.codec.mimeType} - ${s.size}');
      }

      // Always use highest quality for downloads
      final audioStreamInfo = sorted.isNotEmpty ? sorted.first : null;
      if (audioStreamInfo == null) throw Exception('No audio stream found');

      debugPrint('⬇️ [Download] Selected: ${audioStreamInfo.bitrate.kiloBitsPerSecond}kbps ${audioStreamInfo.codec.mimeType}');

      final sanitizedTitle = track.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '');
      final file = File('$dirPath/$sanitizedTitle.${audioStreamInfo.container.name}');

      if (await file.exists()) {
        throw Exception('File already downloaded');
      }

      debugPrint('⬇️ [Download] Target file: ${file.path}');
      debugPrint('⬇️ [Download] Total size: ${audioStreamInfo.size.totalBytes} bytes');

      final stream = yt.videos.streams.get(audioStreamInfo, 0, audioStreamInfo.size.totalBytes);
      final fileStream = file.openWrite();

      final totalBytes = audioStreamInfo.size.totalBytes;
      int downloadedBytes = 0;

      await for (final data in stream) {
        downloadedBytes += data.length;
        fileStream.add(data);
        if (onProgress != null && totalBytes > 0) {
          onProgress(downloadedBytes / totalBytes);
        }
      }

      await fileStream.flush();
      await fileStream.close();

      // Trigger MediaScanner so the file shows up in the device's file manager
      await _scanFile(file.path);

      debugPrint('⬇️ [Download] ✅ Complete: ${file.path} ($downloadedBytes bytes written)');
    } catch (e, st) {
      debugPrint('⬇️ [Download] ❌ Failed: $e');
      debugPrint('⬇️ [Download] Stack trace: $st');
      rethrow;
    } finally {
      yt.close();
    }
  }

  Future<List<MusicTrack>> getDownloadedTracks() async {
    final dir = Directory(_downloadDir);
    if (!await dir.exists()) return [];

    final List<MusicTrack> tracks = [];
    final files = dir.listSync();

    for (var entity in files) {
      if (entity is File) {
        final path = entity.path;
        if (path.endsWith('.m4a') || path.endsWith('.mp3') || path.endsWith('.webm')) {
          final fileName = path.split(Platform.pathSeparator).last;
          final title = fileName.substring(0, fileName.lastIndexOf('.'));
          
          tracks.add(MusicTrack(
            id: path,
            title: title,
            artist: 'Local Download',
            url: path,
            artUrl: 'https://picsum.photos/300/300?random=${path.hashCode}',
            isAsset: false,
            isYouTube: false,
          ));
        }
      }
    }
    return tracks;
  }

  Future<void> deleteTrack(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
      // Also remove from MediaStore
      await _scanFile(path);
    }
  }
}
