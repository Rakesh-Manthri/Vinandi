import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:vinandi/core/services/listening.dart';
import 'package:vinandi/core/models/track.dart';

void main() {
  test(
    'listening totals split across months and years, and combine replays',
    () async {
      final dir = await Directory.systemTemp.createTemp('listening');
      Hive.init(dir.path);
      addTearDown(() async {
        await Hive.close();
        await dir.delete(recursive: true);
      });
      final service = Listening(
        await Hive.openBox('playtime'),
        await Hive.openBox('pending'),
      );
      const song = MusicTrack(
        id: 'a',
        title: 'Song',
        artist: 'Singer',
        url: '/song',
        artUrl: '',
      );
      service.record(song, DateTime(2026, 1, 1, 0, 0, 2), 5000);
      service.record(song, DateTime(2026, 2, 4), 12000);
      service.record(song, DateTime(2026, 2, 5), 7000);
      expect(service.stats(DateTime(2025, 12))['Tracks']!.values.single, 3000);
      expect(service.stats(DateTime(2026, 2))['Artists']!['Singer'], 19000);
      expect(
        service.stats(DateTime(2026, 2), yearly: true)['Artists']!['Singer'],
        21000,
      );
      expect(service.pending.isEmpty, isTrue);
    },
  );
}
