import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/models/position_data.dart';
import '../../../core/models/track.dart';
import '../../../core/services/audio_handler.dart';
import '../../../core/widgets/artwork.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({
    super.key,
    required this.track,
    required this.positionDataStream,
    required this.onTap,
  });

  final MusicTrack track;
  final Stream<PositionData> positionDataStream;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final handler = getIt<AudioHandler>() as MyAudioHandler;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      child: Material(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
                child: Row(
                  children: [
                    Artwork(track.artUrl, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(track.title, style: Theme.of(context).textTheme.titleSmall,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text(track.artist, style: TextStyle(color: colors.onSurfaceVariant),
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                    StreamBuilder<PlayerState>(
                      stream: handler.states,
                      builder: (_, snapshot) {
                        final playing = snapshot.data?.playing ?? handler.isPlaying;
                        return IconButton.filled(
                          tooltip: playing ? 'Pause' : 'Play',
                          icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                          onPressed: playing ? handler.pause : handler.play,
                        );
                      },
                    ),
                    IconButton(
                      tooltip: 'Next track',
                      onPressed: handler.skipToNext,
                      icon: const Icon(Icons.skip_next_rounded),
                    ),
                  ],
                ),
              ),
              RepaintBoundary(
                child: StreamBuilder<PositionData>(
                  stream: positionDataStream,
                  builder: (context, snapshot) {
                    final duration = snapshot.data?.duration.inMilliseconds ?? 0;
                    final elapsed = snapshot.data?.position.inMilliseconds ?? 0;
                    return LinearProgressIndicator(
                      minHeight: 3,
                      value: duration <= 0 ? 0 : (elapsed / duration).clamp(0.0, 1.0),
                      backgroundColor: colors.primary.withValues(alpha: .12),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
