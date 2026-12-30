import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import '../../core/di/service_locator.dart';
import '../../core/services/audio_handler.dart';
import '../../core/services/youtube_service.dart';
import '../../core/widgets/track_context_menu.dart';

void openCatalog(
  BuildContext context,
  String title,
  Map<String, dynamic> endpoint,
) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => Catalog(title, endpoint)),
  );
}

Widget collectionTile(BuildContext context, MusicAlbum album) => ListTile(
  leading: const Icon(Icons.library_music_outlined),
  title: Text(album.title),
  subtitle: Text(album.artist),
  onTap: () => openCatalog(context, album.title, {'browseId': album.id}),
);

class Catalog extends StatefulWidget {
  final String title;
  final Map<String, dynamic> endpoint;
  const Catalog(this.title, this.endpoint, {super.key});
  @override
  State<Catalog> createState() => _CatalogState();
}

class _CatalogState extends State<Catalog> {
  final service = getIt<YouTubeService>();
  final handler = getIt<AudioHandler>() as MyAudioHandler;
  late Future<Map<String, dynamic>> page = service.openPage(widget.endpoint);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: FutureBuilder<Map<String, dynamic>>(
      future: page,
      builder: (context, state) {
        if (state.hasError) {
          return Center(
            child: TextButton(
              onPressed: () =>
                  setState(() => page = service.openPage(widget.endpoint)),
              child: const Text('Catalog unavailable · Retry'),
            ),
          );
        }
        if (!state.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final sections = state.data!['sections'] as List? ?? [];
        final tracks = service.tracksFromMusicSections(sections);
        final albums = service.collections(sections);
        final categories = state.data!['categories'] as List? ?? [];
        if (tracks.isEmpty && albums.isEmpty && categories.isEmpty) {
          return const Center(child: Text('No results for this selection'));
        }
        return ListView(
          children: [
            if (tracks.isNotEmpty)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: () => handler.playTracks(tracks),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Play'),
                  ),
                  TextButton.icon(
                    onPressed: () => handler.playTracks(tracks, shuffle: true),
                    icon: const Icon(Icons.shuffle),
                    label: const Text('Shuffle'),
                  ),
                ],
              ),
            for (final entry in tracks.indexed)
              ListTile(
                title: Text(entry.$2.title),
                subtitle: Text(entry.$2.artist),
                onTap: () => handler.playTracks(tracks, start: entry.$1),
                trailing: IconButton(
                  icon: const Icon(Icons.more_vert),
                  onPressed: () => showTrackContextMenu(context, entry.$2),
                ),
              ),
            for (final album in albums) collectionTile(context, album),
            for (final item in categories)
              ListTile(
                title: Text(item['title']),
                onTap: () => openCatalog(
                  context,
                  item['title'],
                  Map<String, dynamic>.from(item['endpoint']),
                ),
              ),
          ],
        );
      },
    ),
  );
}
