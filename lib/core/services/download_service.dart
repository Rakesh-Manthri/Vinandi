import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/track.dart';

class DownloadService extends ChangeNotifier {
  final progress = <String, double>{};
  final failed = <String, MusicTrack>{};
  final _clients = <String, YoutubeExplode>{};
  final _cancelled = <String>{};
  final active = <String, MusicTrack>{};
  String get quality =>
      Hive.box('SETTINGS').get('downloadQuality', defaultValue: 'High');
  void setQuality(String value) {
    Hive.box('SETTINGS').put('downloadQuality', value);
    notifyListeners();
  }

  Future<Directory> _directory() async {
    final base = await getApplicationSupportDirectory();
    return Directory('${base.path}/downloads').create(recursive: true);
  }

  String _key(String id) => sha256.convert(utf8.encode('youtube:$id')).toString();

  Future<String?> localCopy(MusicTrack track) async {
    if (!track.isYouTube) return null;
    try {
      final box = await Hive.openBox('DOWNLOADS');
      for (final id in {track.id, track.sourceId}) {
        final path = box.get(_key(id))?['url'] as String?;
        if (path != null && await File(path).exists()) return path;
      }
    } catch (error) {
      debugPrint('Could not check the download index: $error');
    }
    return null;
  }

  Future<void> importFiles() async {
    final selection = await FilePicker.pickFiles(
      type: FileType.audio,
      allowMultiple: true,
    );
    if (selection == null) return;
    final dir = await _directory();
    for (final f in selection.files) {
      if (f.path == null || f.name.contains('/') || f.name.contains('\\')) {
        continue;
      }
      final target = File('${dir.path}/${f.name}');
      if (await target.exists()) continue;
      final temp = await File(f.path!).copy('${target.path}.part');
      await temp.rename(target.path);
    }
    notifyListeners();
  }

  void cancel(String id) {
    if (!active.containsKey(id)) return;
    _cancelled.add(id);
    _clients[id]?.close();
  }

  Future<void> downloadTrack(
    MusicTrack track, {
    Function(double)? onProgress,
  }) async {
    final id = track.id;
    if (active.containsKey(id) || !track.isYouTube) return;
    active[id] = track;
    progress[id] = 0;
    failed.remove(id);
    final yt = YoutubeExplode();
    _clients[id] = yt;
    notifyListeners();
    File? temp;
    try {
      final dir = await _directory();
      final key = _key(id);
      final box = await Hive.openBox('DOWNLOADS');
      final prior = box.get(key);
      if (prior != null && await File(prior['url']).exists()) return;
      final manifest = await yt.videos.streams.getManifest(
        VideoId(track.url),
        requireWatchPage: true,
        ytClients: [YoutubeApiClient.androidVr],
      );
      final streams = manifest.audioOnly.sortByBitrate().toList();
      final stream = switch (quality) {
        'Low' => streams.last,
        'Medium' => streams[(streams.length - 1) ~/ 2],
        _ => streams.first,
      };
      final path = '${dir.path}/$key.${stream.container.name}';
      temp = File('$path.part');
      final sink = temp.openWrite();
      var count = 0;
      final total = stream.size.totalBytes;
      try {
        await sink.addStream(
          yt.videos.streams.get(stream, 0, total).map((chunk) {
            if (_cancelled.contains(id)) {
              throw const FileSystemException('Cancelled');
            }
            count += chunk.length;
            if (total > 0) {
              progress[id] = (count / total).clamp(0, 1);
              onProgress?.call(progress[id]!);
              notifyListeners();
            }
            return chunk;
          }),
        );
      } finally {
        await sink.close();
      }
      if (_cancelled.contains(id)) return;
      if (count == 0 || total > 0 && count != total) {
        throw const FileSystemException('Incomplete file');
      }
      await temp.rename(path);
      await box.put(key, {
        ...track.toJson(),
        'id': path,
        'url': path,
        'isYouTube': false,
        'provider': 'local',
        'sourceId': id,
        'shareUrl': track.url,
      });
    } catch (e) {
      if (!_cancelled.contains(id)) failed[id] = track;
    } finally {
      if (!_cancelled.remove(id)) yt.close();
      _clients.remove(id);
      active.remove(id);
      progress.remove(id);
      if (temp != null && await temp.exists()) await temp.delete();
      notifyListeners();
    }
  }

  Future<List<MusicTrack>> getDownloadedTracks() async {
    final dir = await _directory();
    final box = await Hive.openBox('DOWNLOADS');
    final tracks = <MusicTrack>[];
    await for (final file in dir.list(followLinks: false)) {
      if (file is! File || file.path.endsWith('.part')) continue;
      final name = file.uri.pathSegments.last;
      final title = name.replaceFirst(RegExp(r'\.[^./]+$'), '');
      final data = box.get(title);
      tracks.add(
        data == null
            ? MusicTrack(
                id: file.path,
                title: title,
                artist: 'Local download',
                url: file.path,
                artUrl: '',
              )
            : MusicTrack.fromJson({
                ...Map<String, dynamic>.from(data),
                'id': file.path,
                'url': file.path,
              }),
      );
    }
    return tracks;
  }

  Future<void> deleteTrack(String path) async {
    final dir = await _directory();
    final file = File(path);
    if (file.parent.path != dir.path) throw ArgumentError('Outside downloads');
    if (await file.exists()) await file.delete();
    final box = await Hive.openBox('DOWNLOADS');
    await box.delete(file.uri.pathSegments.last.split('.').first);
    notifyListeners();
  }
}
