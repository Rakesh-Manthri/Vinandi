import 'dart:convert';
import 'dart:io';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:crypto/crypto.dart';
import '../models/track.dart';

class LibraryBackup {
  static const boxes = [
    'LIBRARY',
    'FAVOURITES',
    'HISTORY',
    'SEARCH_HISTORY',
    'SETTINGS',
  ];
  static const flags = [
    'autoplay',
    'animatedBackground',
    'darkTheme',
    'equalizerEnabled',
    'loudnessEnabled',
    'crossfade',
  ];
  static const qualities = [
    'audioQuality',
    'thumbnailQuality',
    'downloadQuality',
  ];
  static const settings = [
    ...flags,
    ...qualities,
    'meshSpeed',
    'equalizerPreset',
    'equalizerBands',
    'loudnessGain',
  ];

  static String export({String? playlist}) {
    final values = <String, dynamic>{'version': 1};
    for (final name in boxes) {
      final box = Hive.box(name);
      if (playlist != null) {
        values[name] = {playlist: box.get(playlist)};
        break;
      }
      values[name] = {
        for (final key in box.keys)
          if (name != 'SETTINGS' || settings.contains(key)) key: box.get(key),
      };
    }
    return jsonEncode(values);
  }

  static MusicTrack _track(dynamic raw) {
    final t = MusicTrack.fromJson(Map<String, dynamic>.from(raw as Map));
    if (!['local', 'youtube'].contains(t.provider) ||
        t.id.isEmpty ||
        utf8.encode(t.id).length > 255 ||
        t.url.isEmpty ||
        t.title.isEmpty) {
      throw const FormatException('Invalid track');
    }
    return t;
  }

  static Future<void> restore(
    String source, {
    String? relinkId,
    String? path,
  }) async {
    final raw = jsonDecode(source) as Map<String, dynamic>;
    if (raw.remove('version') != 1 ||
        !raw.containsKey('LIBRARY') ||
        raw.keys.any((k) => !boxes.contains(k))) {
      throw const FormatException('Unknown backup format');
    }
    final updates = <String, Map<String, dynamic>>{};
    for (final name in raw.keys) {
      final box = Hive.box(name);
      final output = updates[name] = {};
      for (final item in (raw[name] as Map<String, dynamic>).entries) {
        final key = item.key;
        final value = item.value;
        if (key.trim().isEmpty || utf8.encode(key).length > 255) {
          throw const FormatException('Invalid key');
        }
        Map<String, dynamic> song(dynamic data) {
          final track = _track(data);
          return {...track.toJson(), if (track.id == relinkId) 'url': path};
        }

        if (name == 'LIBRARY') {
          final songs = <String, dynamic>{};
          for (final data in [
            ...?box.get(key)?['songs'] as List?,
            ...value['songs'] as List,
          ]) {
            final track = song(data);
            songs[track['id']] = track;
          }
          output[key] = {
            'title': key,
            'createdAt': value['createdAt'] as int? ?? 0,
            'songs': songs.values.toList(),
          };
        } else if (name == 'FAVOURITES') {
          final track = song(value);
          if (key != track['id']) {
            throw const FormatException('Invalid favorite');
          }
          output[key] = track;
        } else if (name == 'HISTORY') {
          final track = song(value['track']);
          final count = value['playCount'] as int;
          final last = value['lastPlayed'] as int;
          if (key != track['id'] || count < 0) {
            throw const FormatException('Invalid history');
          }
          final old = box.get(key);
          output[key] = {
            'track': track,
            'playCount': count > (old?['playCount'] ?? 0)
                ? count
                : old?['playCount'] ?? 0,
            'lastPlayed': last > (old?['lastPlayed'] ?? 0)
                ? last
                : old?['lastPlayed'] ?? 0,
          };
        } else if (name == 'SEARCH_HISTORY') {
          output[key] = value as String;
        } else {
          final valid = flags.contains(key)
              ? value is bool
              : qualities.contains(key)
              ? ['Low', 'Medium', 'High'].contains(value)
              : switch (key) {
                  'meshSpeed' => value is num && value >= 0.1 && value <= 3,
                  'loudnessGain' => value is num && value >= 0 && value <= 100,
                  'equalizerBands' =>
                    value is List && value.every((v) => v is num && v.isFinite),
                  'equalizerPreset' => value is String,
                  _ => false,
                };
          if (!valid) throw const FormatException('Invalid setting');
          output[key] = key == 'meshSpeed' ? (value as num).toDouble() : value;
        }
      }
    }
    final saved = {
      for (final name in updates.keys) name: Hive.box(name).toMap(),
    };
    try {
      for (final entry in updates.entries) {
        await Hive.box(entry.key).putAll(entry.value);
      }
    } catch (_) {
      for (final name in updates.keys) {
        final box = Hive.box(name);
        await box.deleteAll(
          updates[name]!.keys.where((k) => !saved[name]!.containsKey(k)),
        );
        await box.putAll(saved[name]!);
      }
      rethrow;
    }
  }

  static Future<String> pickAudio(String path) async {
    final base = await getApplicationSupportDirectory();
    final folder = await Directory(
      '${base.path}/imports',
    ).create(recursive: true);
    final file = File(path);
    final digest = await sha256.bind(file.openRead()).first;
    final copy = File(
      '${folder.path}/$digest.${file.uri.pathSegments.last.split('.').last}',
    );
    if (!await copy.exists()) {
      final part = await file.copy('${copy.path}.part');
      await part.rename(copy.path);
    }
    return copy.path;
  }

  static Future<String?> transfer({
    bool restoreFile = false,
    String? playlist,
  }) async {
    if (restoreFile) {
      final file = await FilePicker.pickFiles(
        withData: true,
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (file == null) return null;
      await restore(utf8.decode(file.files.single.bytes!));
      return 'Library restored. Restart to reload settings.';
    }
    final result = await FilePicker.saveFile(
      fileName: playlist == null ? 'Vinandi.json' : 'Playlist.json',
      bytes: utf8.encode(export(playlist: playlist)),
    );
    return result == null ? null : 'Export saved';
  }
}
