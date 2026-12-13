import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:audio_service/audio_service.dart';
import '../../core/di/service_locator.dart';
import '../../core/models/track.dart';
import '../../core/services/audio_handler.dart';
import '../../core/services/playlist_service.dart';
import '../../core/services/download_service.dart';
import '../../core/widgets/track_context_menu.dart';

class DeviceLibrary extends StatefulWidget {
  const DeviceLibrary({super.key});
  @override
  State<DeviceLibrary> createState() => _DeviceLibraryState();
}

class _DeviceLibraryState extends State<DeviceLibrary> {
  static const channel = MethodChannel('vinandi/library');
  late Future<List<MusicTrack>> songs = scan();
  String group = 'Songs';
  Future<List<MusicTrack>> scan() async {
    final service = getIt<PlaylistService>();
    final tracks = <MusicTrack>[
      ...?service.playlistsNotifier.value['Local Imports'],
      ...await getIt<DownloadService>().getDownloadedTracks(),
    ];
    if (Platform.isAndroid) {
      final sdk = await channel.invokeMethod<int>('sdk');
      final permission = sdk! >= 33 ? Permission.audio : Permission.storage;
      if ((await permission.request()).isGranted) {
        final rows = await channel.invokeListMethod<Map>('songs');
        tracks.addAll(
          rows!.map(
            (row) => MusicTrack.fromJson(Map<String, dynamic>.from(row)),
          ),
        );
      } else if (tracks.isEmpty) {
        throw const FormatException(
          'Allow music access or import audio from Home.',
        );
      }
    }
    return {for (final t in tracks) t.url: t}.values.toList()
      ..sort((a, b) => a.title.compareTo(b.title));
  }

  Widget list(List<MusicTrack> tracks) => ListView.builder(
    itemCount: tracks.length,
    itemBuilder: (context, index) {
      final t = tracks[index];
      return ListTile(
        title: Text(t.title),
        subtitle: Text(t.artist),
        onTap: () => (getIt<AudioHandler>() as MyAudioHandler).playTracks(
          tracks,
          start: index,
        ),
        trailing: IconButton(
          icon: const Icon(Icons.more_vert),
          onPressed: () => showTrackContextMenu(context, t),
        ),
      );
    },
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('On this device'),
      actions: [
        IconButton(
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh),
          onPressed: () => setState(() => songs = scan()),
        ),
      ],
    ),
    body: Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final g in [
                'Songs',
                'Albums',
                'Artists',
                'Genres',
                'Folders',
              ])
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: ChoiceChip(
                    label: Text(g),
                    selected: group == g,
                    onSelected: (_) => setState(() => group = g),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<MusicTrack>>(
            future: songs,
            builder: (context, s) {
              if (s.hasError) {
                return Center(
                  child: Text(
                    s.error is FormatException
                        ? (s.error as FormatException).message
                        : 'Could not scan music. Refresh to retry.',
                  ),
                );
              }
              if (!s.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final tracks = s.data!;
              if (tracks.isEmpty) {
                return const Center(
                  child: Text('Import audio from Home to get started.'),
                );
              }
              if (group == 'Songs') return list(tracks);
              final groups = <String, List<MusicTrack>>{};
              for (final t in tracks) {
                final key = switch (group) {
                  'Albums' => t.album,
                  'Artists' => t.artist,
                  'Genres' => t.genre,
                  _ => t.folder,
                };
                (groups[key == null || key.isEmpty ? 'Unknown' : key] ??= [])
                    .add(t);
              }
              final names = groups.keys.toList()..sort();
              return ListView.builder(
                itemCount: names.length,
                itemBuilder: (context, i) {
                  final name = names[i];
                  return ListTile(
                    title: Text(name),
                    trailing: Text('${groups[name]!.length}'),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => Scaffold(
                          appBar: AppBar(title: Text(name)),
                          body: list(groups[name]!),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}
