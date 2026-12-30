import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import '../models/track.dart';

class Listening {
  final Box logs;
  final Box pending;
  final _clock = Stopwatch();
  final _storage = const FlutterSecureStorage();
  String? _token;
  int? _entry;
  late MusicTrack _track;
  int _heard = 0;
  bool _submitted = false;
  int _started = 0;
  Timer? _timer;
  bool _sending = false;

  Listening(this.logs, this.pending);
  bool get connected => _token != null;
  Future<void> init() async {
    try {
      _token = await _storage.read(key: 'listenbrainz');
    } catch (_) {
      return;
    }
    unawaited(flush());
  }

  Future<void> connect(String token) async {
    final value = token.trim();
    if (value.isEmpty) {
      _token = null;
      await pending.clear();
      await _storage.delete(key: 'listenbrainz');
      return;
    }
    final res = await http
        .get(
          Uri.https('api.listenbrainz.org', '/1/validate-token'),
          headers: {'Authorization': 'Token $value'},
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200 || jsonDecode(res.body)['valid'] != true) {
      throw const FormatException('Invalid token');
    }
    await _storage.write(key: 'listenbrainz', value: value);
    _token = value;
    unawaited(flush());
  }

  void update(
    int? entry,
    MusicTrack? track,
    bool audible, {
    bool replay = false,
  }) {
    if (entry != _entry || replay) {
      checkpoint();
      _entry = entry;
      _heard = 0;
      _started = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      _submitted = false;
    }
    if (track != null) _track = track;
    if (!audible || entry == null || track == null) {
      _clock.stop();
      checkpoint();
      _timer?.cancel();
      _timer = null;
    } else {
      _clock.start();
      _timer ??= Timer.periodic(
        const Duration(seconds: 10),
        (_) => checkpoint(),
      );
    }
  }

  void checkpoint() {
    final delta = _clock.elapsedMilliseconds;
    _clock.reset();
    if (delta <= 0 || _entry == null) return;
    record(_track, DateTime.now(), delta);
    _heard += delta;
    final duration = _track.durationMs;
    if (connected &&
        !_submitted &&
        (duration == null || duration >= 30000) &&
        _heard >= min(240000, (duration ?? 480000) ~/ 2)) {
      _submitted = true;
      final key = '$_started-$_entry';
      pending
          .put(key, {
            'listened_at': _started,
            'track_metadata': {
              'artist_name': _track.artist,
              'track_name': _track.title,
              if (_track.album != null) 'release_name': _track.album,
            },
          })
          .then((_) => flush());
    }
    if (pending.isNotEmpty) unawaited(flush());
  }

  void record(MusicTrack track, DateTime end, int millis) {
    while (millis > 0) {
      final month = end.subtract(const Duration(milliseconds: 1));
      final boundary = end.isUtc
          ? DateTime.utc(month.year, month.month)
          : DateTime(month.year, month.month);
      final slice = min(millis, end.difference(boundary).inMilliseconds);
      final key = '${month.year}-${month.month}';
      final data = Map.from(logs.get(key, defaultValue: {}));
      final old = data[track.id]?['ms'] as int? ?? 0;
      data[track.id] = {
        'ms': old + slice,
        'artist': track.artist,
        'title': track.title,
      };
      logs.put(key, data);
      millis -= slice;
      end = boundary;
    }
  }

  Map<String, Map<String, int>> stats(DateTime now, {bool yearly = false}) {
    final artists = <String, int>{};
    final tracks = <String, int>{};
    for (final key in logs.keys) {
      if (yearly
          ? !key.toString().startsWith('${now.year}-')
          : key != '${now.year}-${now.month}') {
        continue;
      }
      for (final row in (logs.get(key) as Map).values) {
        final ms = row['ms'] as int;
        final artist = row['artist'] as String;
        final title = '${row["title"]} · $artist';
        artists[artist] = (artists[artist] ?? 0) + ms;
        tracks[title] = (tracks[title] ?? 0) + ms;
      }
    }
    return {'Artists': artists, 'Tracks': tracks};
  }

  DateTime _retry = DateTime(0);
  Future<void> flush() async {
    if (!connected || _sending || DateTime.now().isBefore(_retry)) return;
    _sending = true;
    try {
      for (final key in pending.keys.toList()) {
        if (!connected) break;
        final res = await http
            .post(
              Uri.https('api.listenbrainz.org', '/1/submit-listens'),
              headers: {
                'Authorization': 'Token $_token',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'listen_type': 'single',
                'payload': [pending.get(key)],
              }),
            )
            .timeout(const Duration(seconds: 12));
        if (res.statusCode != 200) {
          _retry = DateTime.now().add(const Duration(minutes: 2));
          break;
        }
        await pending.delete(key);
      }
    } catch (_) {
      _retry = DateTime.now().add(const Duration(minutes: 2));
    } finally {
      _sending = false;
    }
  }
}
