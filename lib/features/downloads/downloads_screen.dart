import 'dart:io';
import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/widgets/mesh_background.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/service_locator.dart';
import '../../core/services/download_service.dart';
import '../../core/services/audio_handler.dart';
import '../../core/models/track.dart';

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  final _downloadService = getIt<DownloadService>();
  List<MusicTrack> _tracks = [];
  bool _isLoading = true;
  int bytes = 0;
  @override
  void dispose() {
    _downloadService.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (_downloadService.active.isEmpty) {
      _loadDownloads();
    } else {
      setState(() {});
    }
  }

  Future<void> _clean() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete all downloaded copies?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    for (final track in _tracks) {
      await _downloadService.deleteTrack(track.url);
    }
  }

  @override
  void initState() {
    super.initState();
    _downloadService.addListener(_changed);
    _loadDownloads();
  }

  Future<void> _loadDownloads() async {
    setState(() => _isLoading = true);
    try {
      final tracks = await _downloadService.getDownloadedTracks();
      var size = 0;
      for (final track in tracks) {
        size += await File(track.url).length();
      }
      if (!mounted) return;
      setState(() {
        bytes = size;
        _tracks = tracks;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading downloads: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  MyAudioHandler get handler => getIt<AudioHandler>() as MyAudioHandler;

  Future<void> _deleteTrack(MusicTrack track) async {
    try {
      await _downloadService.deleteTrack(track.url);
      await _loadDownloads();
    } catch (e) {
      debugPrint('Error deleting track: $e');
    }
  }

  void _confirmDeleteTrack(MusicTrack track) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.transparent,
          contentPadding: EdgeInsets.zero,
          content: GlassContainer(
            blur: 20,
            opacity: Theme.of(context).brightness == Brightness.dark
                ? 0.2
                : 0.1,
            padding: const EdgeInsets.all(24),
            borderRadius: BorderRadius.circular(28),
            borderWidth: 1.0,
            borderColor: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.15),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Delete Download',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Are you sure you want to delete "${track.title}" from your device?',
                  style: TextStyle(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.7),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.withValues(alpha: 0.2),
                        foregroundColor: Colors.redAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        _deleteTrack(track);
                      },
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MeshBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Custom Navigation Bar
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 16.0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: GlassContainer(
                        blur: 15,
                        opacity: 0.2,
                        padding: const EdgeInsets.all(12),
                        borderRadius: BorderRadius.circular(20),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Theme.of(context).colorScheme.onSurface,
                          size: 20,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Downloads',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Import existing downloads',
                      icon: const Icon(Icons.file_open),
                      onPressed: () async {
                        try {
                          await _downloadService.importFiles();
                          if (mounted) await _loadDownloads();
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Could not import audio'),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),

              ListTile(
                title: Text('${(bytes / 1048576).toStringAsFixed(1)} MB'),
                subtitle: const Text('Download quality'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButton<String>(
                      value: _downloadService.quality,
                      items: [
                        for (final q in ['High', 'Medium', 'Low'])
                          DropdownMenuItem(value: q, child: Text(q)),
                      ],
                      onChanged: (q) => _downloadService.setQuality(q!),
                    ),
                    IconButton(
                      onPressed: _tracks.isEmpty ? null : _clean,
                      tooltip: 'Delete all downloads',
                      icon: const Icon(Icons.delete_sweep_outlined),
                    ),
                  ],
                ),
              ),
              if (_downloadService.active.isNotEmpty ||
                  _downloadService.failed.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 125),
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final track in _downloadService.active.values)
                        ListTile(
                          title: Text(track.title, maxLines: 1),
                          subtitle: LinearProgressIndicator(
                            value: _downloadService.progress[track.id],
                          ),
                          trailing: IconButton(
                            tooltip: 'Cancel',
                            onPressed: () => _downloadService.cancel(track.id),
                            icon: const Icon(Icons.cancel),
                          ),
                        ),
                      for (final track in _downloadService.failed.values)
                        ListTile(
                          title: Text(track.title, maxLines: 1),
                          trailing: TextButton(
                            onPressed: () =>
                                _downloadService.downloadTrack(track),
                            child: const Text('Retry'),
                          ),
                        ),
                    ],
                  ),
                ),
              // Content
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _buildTrackList(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrackList(BuildContext context) {
    if (_tracks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.download_done_rounded,
              size: 64,
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No downloads yet',
              style: TextStyle(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.6),
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Download tracks from YouTube Search to listen offline!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.4),
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Play / Shuffle Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => handler.playTracks(_tracks),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Play All'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VinandiTheme.teal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    handler.playTracks(_tracks, shuffle: true);
                  },
                  icon: Icon(
                    Icons.shuffle_rounded,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  label: Text(
                    'Shuffle',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.2),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Tracks Scrollable List
        Expanded(
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            itemCount: _tracks.length,
            itemBuilder: (context, index) {
              final track = _tracks[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                child: GlassContainer(
                  blur: 15,
                  opacity: 0.08,
                  borderRadius: BorderRadius.circular(20),
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      // Thumbnail
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 48,
                          height: 48,
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.1),
                          child: Icon(
                            Icons.music_note,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withValues(alpha: 0.4),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Text Metadata
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              track.artist,
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.6),
                                fontSize: 13,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),

                      // Actions
                      IconButton(
                        icon: const Icon(Icons.play_arrow_rounded),
                        color: VinandiTheme.gold,
                        onPressed: () => handler.playTracks(
                          _tracks,
                          start: _tracks.indexOf(track),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                        ),
                        color: Colors.redAccent.withValues(alpha: 0.8),
                        onPressed: () => _confirmDeleteTrack(track),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
