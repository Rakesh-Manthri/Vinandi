import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import '../../../core/services/audio_handler.dart';
import '../../../core/di/service_locator.dart';
import 'package:just_audio/just_audio.dart';
import '../../../core/widgets/glass_container.dart';
import '../../../core/theme/neo_shadow.dart';
import '../../../core/models/track.dart';
import '../../../core/models/position_data.dart';
import '../../../core/theme/app_theme.dart';

class MiniPlayer extends StatelessWidget {
  final AudioPlayer player;
  final MusicTrack track;
  final Stream<PositionData> positionDataStream;
  final VoidCallback onTap;

  const MiniPlayer({
    super.key,
    required this.player,
    required this.track,
    required this.positionDataStream,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        child: GlassContainer(
          opacity: 0.18,
          padding: EdgeInsets.zero,
          borderRadius: BorderRadius.circular(24),
          shadows: NeoShadow.softLift,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    // Album art thumbnail
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        track.artUrl,
                        cacheWidth: 144,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 44,
                          height: 44,
                          color: Colors.grey[900],
                          child: const Icon(
                            Icons.music_note,
                            color: Colors.white54,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Title and Artist
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            track.artist,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Action controls
                    StreamBuilder<PlayerState>(
                      stream: (getIt<AudioHandler>() as MyAudioHandler).states,
                      builder: (context, snapshot) {
                        final playerState = snapshot.data;
                        final playing = playerState?.playing;
                        final processingState = playerState?.processingState;

                        if (processingState == ProcessingState.loading ||
                            processingState == ProcessingState.buffering) {
                          return const SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(
                              color: VinandiTheme.gold,
                              strokeWidth: 2,
                            ),
                          );
                        }

                        return IconButton(
                          icon: Icon(
                            playing == true
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: Colors.white,
                          ),
                          iconSize: 28,
                          onPressed: () {
                            if (playing == true) {
                              getIt<AudioHandler>().pause();
                            } else {
                              getIt<AudioHandler>().play();
                            }
                          },
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.skip_next_rounded,
                        color: Colors.white70,
                      ),
                      iconSize: 28,
                      onPressed: () {
                        getIt<AudioHandler>().skipToNext();
                      },
                    ),
                  ],
                ),
              ),
              // Slim progress bar along the bottom edge of the mini player
              StreamBuilder<PositionData>(
                stream: positionDataStream,
                builder: (context, snapshot) {
                  final positionData = snapshot.data;
                  final position = positionData?.position ?? Duration.zero;
                  final duration = positionData?.duration ?? Duration.zero;

                  double progress = 0.0;
                  if (duration.inMilliseconds > 0) {
                    progress =
                        position.inMilliseconds / duration.inMilliseconds;
                  }

                  return Container(
                    height: 2.5,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(24),
                        bottomRight: Radius.circular(24),
                      ),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: progress.clamp(0.0, 1.0),
                      child: Container(
                        decoration: const BoxDecoration(
                          color: VinandiTheme.gold,
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(24),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
