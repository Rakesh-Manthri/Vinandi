import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/track.dart';

class DownloadService {
  Future<String> _getDownloadPath() async {
    final base=await getApplicationSupportDirectory();
    return (await Directory('${base.path}/downloads').create(recursive:true)).path;
  }

  Future<void> importFiles() async {
    final picked=await FilePicker.pickFiles(type:FileType.audio,allowMultiple:true);
    if(picked==null)return;
    final folder=await _getDownloadPath();
    for(final file in picked.files){
      if(file.path==null || file.name.contains('/') || file.name.contains('\\'))continue;
      final target=File('$folder/${file.name}');
      if(!await target.exists())await File(file.path!).copy(target.path);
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
    final dir = Directory(await _getDownloadPath());
    if (!await dir.exists()) return [];

    final List<MusicTrack> tracks = [];
    final files = dir.listSync();

    for (var entity in files) {
      if (entity is File) {
        final path = entity.path;
        if (!path.endsWith('.part') && entity.uri.pathSegments.last.contains('.')) {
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

    }
  }
}
