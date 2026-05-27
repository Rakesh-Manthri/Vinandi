import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/track.dart';

class DownloadService {
  final YoutubeExplode _yt = YoutubeExplode();

  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      if (await Permission.audio.request().isGranted ||
          await Permission.storage.request().isGranted || 
          await Permission.manageExternalStorage.request().isGranted) {
        return true;
      }
      return false;
    }
    return true; // iOS handles it via Info.plist mostly
  }

  Future<String?> _getDownloadPath() async {
    Directory? dir;
    if (Platform.isAndroid) {
      // Use Downloads directory
      dir = Directory('/storage/emulated/0/Download/Vinandi');
      if (!await dir.exists()) {
        try {
          await dir.create(recursive: true);
        } catch (_) {
          dir = await getExternalStorageDirectory();
        }
      }
    } else {
      dir = await getApplicationDocumentsDirectory();
    }
    return dir?.path;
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
    if (!hasPermission) throw Exception('Storage permission denied');

    final dirPath = await _getDownloadPath();
    if (dirPath == null) throw Exception('Could not access storage directory');

    final videoId = _extractVideoId(track.url);
    final manifest = await _yt.videos.streamsClient.getManifest(videoId);
    
    // Always use highest quality for downloads
    final audioStreamInfo = manifest.audioOnly.sortByBitrate().firstOrNull;
    if (audioStreamInfo == null) throw Exception('No audio stream found');

    final sanitizedTitle = track.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '');
    final file = File('$dirPath/$sanitizedTitle.${audioStreamInfo.container.name}');

    if (await file.exists()) {
      throw Exception('File already downloaded');
    }

    final stream = _yt.videos.streamsClient.get(audioStreamInfo, 0, audioStreamInfo.size.totalBytes);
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

    debugPrint('🎵 Download complete: ${file.path}');
  }

  Future<List<MusicTrack>> getDownloadedTracks() async {
    final dirPath = await _getDownloadPath();
    if (dirPath == null) return [];

    final dir = Directory(dirPath);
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
            artUrl: 'https://picsum.photos/300/300?random=${path.hashCode}', // Placeholder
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
