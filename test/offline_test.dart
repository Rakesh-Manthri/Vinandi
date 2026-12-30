import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:vinandi/core/models/track.dart';
import 'package:vinandi/core/services/download_service.dart';
import 'package:vinandi/core/services/music_provider.dart';
import 'package:vinandi/core/services/playlist_service.dart';
import 'package:vinandi/core/widgets/saavn_link.dart';

void main() {
  const local = MusicTrack(
    id: 'one', title: 'Morning', artist: 'Test', url: '/one', artUrl: '',
    album: 'First', genre: 'Jazz',
  );
  const online = MusicTrack(
    id: 'two', title: 'Morning', artist: 'Test', url: 'https://youtu.be/two',
    artUrl: '', isYouTube: true,
  );

  test('offline search matches multiple fields and deduplicates saved tracks', () {
    final songs = [online, local, local];
    expect(filterLocalTracks(songs, 'Jazz FIRST test'), [local]);
    expect(filterLocalTracks(songs, 'morning'), [local]);
    expect(filterLocalTracks(songs, 'other'), isEmpty);
  });

  test('external search keeps query characters inside one path segment', () {
    final url = saavnSearch(' A/B & C?# ');
    expect(url.host, 'www.jiosaavn.com');
    expect(url.pathSegments, ['search', 'A/B & C?#']);
  });

  test('queue saves in order, never overwrites, and stale copies fall back', () async {
    final dir = await Directory.systemTemp.createTemp('vinandi');
    Hive.init(dir.path);
    addTearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });
    final library = PlaylistService();
    await library.init();
    await library.saveQueue(' Mix ', [online, local, online]);
    final data = Hive.box('LIBRARY').get('Mix')['songs'] as List;
    expect(data.map((song) => song['id']), ['two', 'one']);
    await expectLater(library.saveQueue('Mix', [local]), throwsFormatException);

    final box = await Hive.openBox('DOWNLOADS');
    final file = await File('${dir.path}/sample').create();
    final key = sha256.convert(utf8.encode('youtube:two')).toString();
    await box.put(key, {'url': file.path});
    final service = DownloadService();
    expect(await service.localCopy(online), file.path);
    await file.delete();
    expect(await service.localCopy(online), isNull);
  });
}
