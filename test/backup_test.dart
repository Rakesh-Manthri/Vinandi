import 'dart:io';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:vinandi/core/services/backup.dart';

void main() {
  test(
    'legacy tracks survive repeated restores and invalid settings prevent any write',
    () async {
      final dir = await Directory.systemTemp.createTemp('library');
      Hive.init(dir.path);
      addTearDown(() async {
        await Hive.close();
        await dir.delete(recursive: true);
      });
      for (final name in LibraryBackup.boxes) {
        await Hive.openBox(name);
      }
      final library = Hive.box('LIBRARY');
      await library.put('Mix', {
        'songs': [
          {'id': 'a', 'title': 'A', 'url': '/a.mp3'},
        ],
      });
      final backup = LibraryBackup.export();
      await library.clear();
      final invalid = jsonDecode(backup);
      invalid['SETTINGS'] = {'meshSpeed': 0};
      await expectLater(
        LibraryBackup.restore(jsonEncode(invalid)),
        throwsFormatException,
      );
      expect(library.isEmpty, isTrue);
      await LibraryBackup.restore(backup);
      await LibraryBackup.restore(backup);
      expect(library.get('Mix')['songs'], hasLength(1));
      await LibraryBackup.restore(backup, relinkId: 'a', path: '/new.mp3');
      expect(library.get('Mix')['songs'].first['url'], '/new.mp3');
    },
  );
}
