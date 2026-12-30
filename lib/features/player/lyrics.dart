import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/models/track.dart';
import '../../core/services/audio_handler.dart';
import '../../core/services/music_provider.dart';

typedef Cue = ({Duration? time, String text});
final _stamp = RegExp(r'\[(\d+):(\d\d(?:[.:]\d+)?)\]');
final _word = RegExp(r'<(\d+):(\d\d(?:\.\d+)?)>');
Duration _time(Match m) => Duration(
  minutes: int.parse(m[1]!),
  milliseconds: (double.parse(m[2]!.replaceAll(':', '.')) * 1000).round(),
);

List<Cue> parseLyrics(String raw) {
  final lines = <Cue>[];
  for (final line in const LineSplitter().convert(raw)) {
    final text = line.replaceAll(_stamp, '').trim();
    if (text.isEmpty || text.startsWith('[')) continue;
    final times = _stamp.allMatches(line);
    if (times.isEmpty) lines.add((time: null, text: text));
    for (final match in times) {
      lines.add((time: _time(match), text: text));
    }
  }
  if (lines.any((l) => l.time != null)) {
    lines.removeWhere((l) => l.time == null);
    lines.sort((a, b) => a.time!.compareTo(b.time!));
  }
  return lines;
}

Future<List<Cue>> lyricsFor(MusicTrack track, Duration? duration) async {
  if (track.url.startsWith('/')) {
    final file = File(track.url.replaceFirst(RegExp(r'\.[^./]+$'), '.lrc'));
    if (file.path != track.url && await file.exists()) {
      final lines = parseLyrics(await file.readAsString());
      if (lines.isNotEmpty) return lines;
    }
  }
  final cache = await Hive.openBox<String>('LYRICS');
  final key = base64Url.encode(utf8.encode(track.id));
  if (key.length <= 255 && cache.containsKey(key)) {
    return parseLyrics(cache.get(key)!);
  }
  if (duration == null && track.isYouTube) {
    try {
      final data = await providerFor(
        track.provider,
      ).metadata(track).timeout(const Duration(seconds: 4));
      if (data.durationMs != null) {
        duration = Duration(milliseconds: data.durationMs!);
      }
    } catch (_) {
      /* Retry by artist and title when duration is unavailable. */
    }
  }
  final uri = Uri.https('lrclib.net', '/api/search', {
    'track_name': track.title,
    'artist_name': track.artist,
  });
  final res = await http
      .get(
        uri,
        headers: {
          'User-Agent':
              'Vinandi/1.1 (https://github.com/Rakesh-Manthri/Vinandi)',
        },
      )
      .timeout(const Duration(seconds: 10));
  if (res.statusCode != 200) throw const HttpException('Lyrics unavailable');
  String? raw;
  for (final entry in jsonDecode(res.body) as List) {
    if (duration != null &&
        duration.inSeconds > 0 &&
        entry['duration'] is num &&
        (duration.inSeconds - entry['duration']).abs() > 5) {
      continue;
    }
    final synced = entry['syncedLyrics'] as String?;
    if (synced != null && synced.isNotEmpty) {
      raw = synced;
      break;
    }
    raw ??= entry['plainLyrics'] as String?;
  }
  if (raw == null) return [];
  if (key.length <= 255) await cache.put(key, raw);
  return parseLyrics(raw);
}

int activeCue(List<Cue> cues, Duration now) {
  var low = 0;
  var high = cues.length;
  while (low < high) {
    final mid = (low + high) ~/ 2;
    final time = cues[mid].time;
    if (time == null || time > now) {
      high = mid;
    } else {
      low = mid + 1;
    }
  }
  return low - 1;
}

class Lyrics extends StatefulWidget {
  final MusicTrack track;
  final MyAudioHandler handler;
  const Lyrics(this.track, this.handler, {super.key});
  @override
  State<Lyrics> createState() => _LyricsState();
}

class _LyricsState extends State<Lyrics> {
  final scroll = ScrollController();
  int active = -1;
  late Future<List<Cue>> lines = _load();
  List<List<RegExpMatch>> words = [];
  Stream<({int line, int word})>? changes;

  Future<List<Cue>> _load() async {
    final cues = await lyricsFor(widget.track, widget.handler.player.duration);
    words = [for (final cue in cues) _word.allMatches(cue.text).toList()];
    if (mounted && cues.isNotEmpty && cues.first.time != null) {
      changes = widget.handler.positions.map((now) {
        final line = activeCue(cues, now);
        final word = line < 0 ? -1 : words[line].lastIndexWhere((m) => _time(m) <= now);
        return (line: line, word: word);
      }).distinct();
    }
    return cues;
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Cue>>(
    future: lines,
    builder: (context, s) {
      if (s.hasError) {
        return Center(
          child: TextButton.icon(
            onPressed: () {
              setState(() {
                lines = _load();
              });
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Retry lyrics'),
          ),
        );
      }
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      final cues = s.data!;
      if (cues.isEmpty) return const Center(child: Text('No lyrics found'));
      return StreamBuilder<({int line, int word})>(
        stream: changes,
        builder: (context, pos) {
          final next = pos.data?.line ?? -1;
          if (active != next) {
            active = next;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && scroll.hasClients) {
                scroll.animateTo(
                  (active * 76.0 - 76).clamp(
                    0,
                    scroll.position.maxScrollExtent,
                  ),
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                );
              }
            });
          }
          return ListView.builder(
            controller: scroll,
            itemCount: cues.length,
            itemExtent: 76,
            itemBuilder: (context, i) {
              final cue = cues[i];
              final markers = words[i];
              final spans = <TextSpan>[];
              int offset = 0;
              for (final (index, word) in markers.indexed) {
                spans.add(
                  TextSpan(text: cue.text.substring(offset, word.start)),
                );
                offset = word.end;
                final end = index == markers.length - 1
                    ? cue.text.length
                    : markers[index + 1].start;
                spans.add(
                  TextSpan(
                    text: cue.text.substring(offset, end),
                    style: TextStyle(
                      color: i == active && index <= (pos.data?.word ?? -1)
                          ? Colors.amber
                          : null,
                    ),
                  ),
                );
                offset = end;
              }
              return InkWell(
                onTap: cue.time == null
                    ? null
                    : () => widget.handler.seek(cue.time!),
                child: Center(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        ...spans,
                        TextSpan(text: cue.text.substring(offset)),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: i == active
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: i == active || cue.time == null
                          ? Colors.white
                          : Colors.white60,
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    },
  );
}
