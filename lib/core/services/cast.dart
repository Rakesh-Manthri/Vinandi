import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import '../models/track.dart';
import '../di/service_locator.dart';
import 'youtube_service.dart';

class CastSession extends ChangeNotifier {
  static const channel = MethodChannel('vinandi/cast');
  Duration position = Duration.zero;
  bool playing = false;
  bool buffering = false;
  Timer? timer;
  bool get active => timer != null;
  bool _polling = false;

  Future<Map<String, String>> devices() async {
    await channel.invokeMethod('scan');
    try {
      for (var i = 0; i < 8; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 650));
        final results = await channel.invokeMapMethod<String, String>(
          'devices',
        );
        if (results != null && results.isNotEmpty) return results;
      }
      return {};
    } finally {
      await channel.invokeMethod('stopScan');
    }
  }

  Future<void> connect(
    String id,
    MusicTrack track,
    Duration start,
    bool Function() current,
  ) async {
    if (!track.isYouTube) {
      throw UnsupportedError('Only network media can be cast');
    }
    final source = await getIt<YouTubeService>()
        .getAudioStreamUrl(track.sourceId)
        .timeout(const Duration(seconds: 15));
    if (!current()) return;
    await channel.invokeMethod('connect', {'id': id});
    try {
      for (var i = 0; i < 25; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (!current()) break;
        if (await channel.invokeMethod('status') == null) continue;
        final ok = await channel
            .invokeMethod<bool>('load', {
              'title': track.title,
              'artist': track.artist,
              'url': source.url,
              'type': source.mime,
              'position': start.inMilliseconds,
            })
            .timeout(const Duration(seconds: 20));
        if (ok != true || !current()) break;
        position = start;
        playing = true;
        timer = Timer.periodic(
          const Duration(milliseconds: 750),
          (_) => refresh(),
        );
        notifyListeners();
        return;
      }
      throw StateError('Receiver unavailable');
    } catch (_) {
      await channel.invokeMethod('disconnect');
      rethrow;
    }
  }

  Future<void> refresh() async {
    if (!active || _polling) return;
    _polling = true;
    try {
      final status = await channel.invokeMapMethod<String, dynamic>('status');
      if (!active) return;
      if (status == null ||
          status['finished'] == true ||
          status['failed'] == true) {
        await disconnect();
        return;
      }
      position = Duration(milliseconds: status['position']);
      playing = status['playing'];
      buffering = status['buffering'];
      notifyListeners();
    } on PlatformException {
      await disconnect();
    } finally {
      _polling = false;
    }
  }

  Future<void> control(String action, [Duration? target]) async {
    try {
      await channel.invokeMethod(action, {'position': target?.inMilliseconds});
      await refresh();
    } on PlatformException {
      await disconnect();
    }
  }

  Future<void> disconnect() async {
    if (!active) return;
    timer?.cancel();
    timer = null;
    playing = false;
    buffering = false;
    try {
      await channel.invokeMethod('disconnect');
    } on PlatformException catch (e) {
      debugPrint('$e');
    }
    notifyListeners();
  }
}
