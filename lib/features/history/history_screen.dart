import 'package:flutter/material.dart';
import '../../core/models/track.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/di/service_locator.dart';
import '../../core/services/playlist_service.dart';

class HistoryScreen extends StatefulWidget {
  final Function(MusicTrack track) onPlayTrack;
  final MusicTrack? currentTrack;

  const HistoryScreen({
    super.key,
    required this.onPlayTrack,
    this.currentTrack,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _playlistService = getIt<PlaylistService>();
  List<MusicTrack> _history = [];

  @override
  void initState() {
    super.initState();
    _playlistService.historyNotifier.addListener(_loadHistory);
    _loadHistory();
  }

  @override
  void dispose() {
    _playlistService.historyNotifier.removeListener(_loadHistory);
    super.dispose();
  }

  void _loadHistory() {
    if (!mounted) return;
    setState(() {
      _history = _playlistService.getFullHistory();
    });
  }

  void _confirmClearHistory(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.transparent,
          contentPadding: EdgeInsets.zero,
          content: GlassContainer(
            blur: 20,
            opacity: Theme.of(context).brightness == Brightness.dark
                ? 0.1
                : 0.5,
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
                  'Clear History',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Are you sure you want to clear your listening history? This action cannot be undone.',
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
                      onPressed: () async {
                        Navigator.pop(context); // Close dialog
                        await _playlistService.clearHistory();
                      },
                      child: const Text('Clear'),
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
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: VinandiTheme.gold,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Listening History',
          style: TextStyle(
            color: VinandiTheme.offWhite,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          if (_history.isNotEmpty)
            IconButton(
              icon: const Icon(
                Icons.delete_sweep_rounded,
                color: Colors.redAccent,
              ),
              onPressed: () => _confirmClearHistory(context),
            ),
        ],
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRect(
          child: GlassContainer(
            blur: 15,
            opacity: 0.3,
            borderRadius: BorderRadius.zero,
            child: Container(color: Colors.transparent),
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              VinandiTheme.darkBg,
              VinandiTheme.deepTeal.withValues(alpha: 0.3),
              VinandiTheme.darkBg,
            ],
          ),
        ),
        child: SafeArea(
          child: _history.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.history_rounded,
                        size: 64,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.2),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No history yet',
                        style: TextStyle(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.5),
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  itemCount: _history.length,
                  itemBuilder: (context, index) {
                    final track = _history[index];
                    final isActive = widget.currentTrack?.id == track.id;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: GestureDetector(
                        onTap: () => widget.onPlayTrack(track),
                        child: GlassContainer(
                          blur: 15,
                          opacity: isActive ? 0.2 : 0.08,
                          borderRadius: BorderRadius.circular(20),
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              // Thumbnail
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  track.artUrl,
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Container(
                                        width: 48,
                                        height: 48,
                                        color: Colors.grey[800],
                                        child: const Icon(
                                          Icons.music_note,
                                          color: Colors.white30,
                                        ),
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
                                        color: isActive
                                            ? VinandiTheme.gold
                                            : Theme.of(
                                                context,
                                              ).colorScheme.onSurface,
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
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withValues(alpha: 0.6),
                                        fontSize: 13,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),

                              // Action
                              IconButton(
                                icon: Icon(
                                  isActive
                                      ? Icons.volume_up_rounded
                                      : Icons.play_arrow_rounded,
                                ),
                                color: isActive
                                    ? VinandiTheme.gold
                                    : Theme.of(context).colorScheme.onSurface
                                          .withValues(alpha: 0.6),
                                onPressed: () => widget.onPlayTrack(track),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close_rounded, size: 20),
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.4),
                                onPressed: () async {
                                  await _playlistService.removeTrackFromHistory(
                                    track,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
