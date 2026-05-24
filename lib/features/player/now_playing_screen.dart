import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/theme/neo_shadow.dart';
import '../../core/models/track.dart';
import '../../core/models/position_data.dart';
import '../../core/theme/app_theme.dart';

class NowPlayingScreen extends StatefulWidget {
  final AudioPlayer player;
  final MusicTrack track;
  final Stream<PositionData> positionDataStream;

  const NowPlayingScreen({
    super.key,
    required this.player,
    required this.track,
    required this.positionDataStream,
  });

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  bool _isFavorited = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: 0.4),
      body: Stack(
        children: [
          // Blurred background image matching the album art
          Positioned.fill(
            child: Image.network(
              widget.track.artUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  Container(color: Colors.transparent),
            ),
          ),
          Positioned.fill(
            child: GlassContainer(
              blur: 50,
              opacity: 0.75,
              borderRadius: BorderRadius.zero,
              child: Container(color: Colors.black12),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 16.0,
              ),
              child: Column(
                children: [
                  // Top Navigation Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: GlassContainer(
                          blur: 15,
                          opacity: 0.2,
                          padding: const EdgeInsets.all(12),
                          borderRadius: BorderRadius.circular(20),
                          child: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                      const Text(
                        'Now Playing',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      GlassContainer(
                        blur: 15,
                        opacity: 0.2,
                        padding: const EdgeInsets.all(12),
                        borderRadius: BorderRadius.circular(20),
                        child: const Icon(
                          Icons.more_horiz_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ],
                  ),

                  const Spacer(),

                  // Sleek Modern Album Art Card (Pulsing/Scaling on Playback)
                  StreamBuilder<PlayerState>(
                    stream: widget.player.playerStateStream,
                    builder: (context, snapshot) {
                      final playing = snapshot.data?.playing ?? false;
                      return AnimatedScale(
                        scale: playing ? 1.04 : 0.96,
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutBack,
                        child: Container(
                          width: 290,
                          height: 290,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(32),
                            boxShadow: playing
                                ? NeoShadow.intenseLift
                                : NeoShadow.softLift,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.12),
                              width: 1.5,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(30),
                            child: Image.network(
                              widget.track.artUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                    color: Colors.grey[900],
                                    child: const Icon(
                                      Icons.music_note,
                                      color: Colors.white54,
                                      size: 64,
                                    ),
                                  ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  const Spacer(),

                  // Song Metadata
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.track.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.track.artist,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _isFavorited = !_isFavorited;
                          });
                        },
                        child: Icon(
                          _isFavorited ? Icons.favorite : Icons.favorite_border,
                          color: _isFavorited
                              ? Colors.cyanAccent
                              : Colors.white70,
                          size: 32,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // Position Progress Slider
                  StreamBuilder<PositionData>(
                    stream: widget.positionDataStream,
                    builder: (context, snapshot) {
                      final positionData = snapshot.data;
                      final position = positionData?.position ?? Duration.zero;
                      final duration = positionData?.duration ?? Duration.zero;

                      return Column(
                        children: [
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 4.0,
                              activeTrackColor: VinandiTheme.gold,
                              inactiveTrackColor: VinandiTheme.gold.withValues(
                                alpha: 0.2,
                              ),
                              thumbColor: VinandiTheme.gold,
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 6.0,
                              ),
                              overlayColor: VinandiTheme.gold.withValues(alpha: 0.15),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 16.0,
                              ),
                            ),
                            child: Slider(
                              min: 0.0,
                              max: duration.inMilliseconds.toDouble(),
                              value: position.inMilliseconds.toDouble().clamp(
                                0.0,
                                duration.inMilliseconds.toDouble(),
                              ),
                              onChanged: (value) {
                                widget.player.seek(
                                  Duration(milliseconds: value.round()),
                                );
                              },
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _formatDuration(position),
                                  style: const TextStyle(
                                    color: Colors.white60,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  _formatDuration(duration),
                                  style: const TextStyle(
                                    color: Colors.white60,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 32),

                  // Player Operations Console
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Shuffle Control Placeholder
                      const Icon(
                        Icons.shuffle_rounded,
                        color: Colors.white60,
                        size: 26,
                      ),

                      // Skip Prev Control
                      GestureDetector(
                        onTap: () {
                          // Standard action placeholder
                        },
                        child: const Icon(
                          Icons.skip_previous_rounded,
                          color: Colors.white,
                          size: 44,
                        ),
                      ),

                      // Play / Pause Circle
                      StreamBuilder<PlayerState>(
                        stream: widget.player.playerStateStream,
                        builder: (context, snapshot) {
                          final playerState = snapshot.data;
                          final processingState = playerState?.processingState;
                          final playing = playerState?.playing;

                          if (processingState == ProcessingState.loading ||
                              processingState == ProcessingState.buffering) {
                            return Container(
                              width: 80.0,
                              height: 80.0,
                              padding: const EdgeInsets.all(16),
                              child: const CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            );
                          } else if (playing != true) {
                            return GestureDetector(
                              onTap: widget.player.play,
                              child: Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: VinandiTheme.gold,
                                  boxShadow: NeoShadow.softLift,
                                ),
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  color: VinandiTheme.darkBg,
                                  size: 44,
                                ),
                              ),
                            );
                          } else if (processingState !=
                              ProcessingState.completed) {
                            return GestureDetector(
                              onTap: widget.player.pause,
                              child: Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: VinandiTheme.gold,
                                  boxShadow: NeoShadow.softLift,
                                ),
                                child: const Icon(
                                  Icons.pause_rounded,
                                  color: VinandiTheme.darkBg,
                                  size: 44,
                                ),
                              ),
                            );
                          } else {
                            return GestureDetector(
                              onTap: () => widget.player.seek(Duration.zero),
                              child: Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: VinandiTheme.gold,
                                  boxShadow: NeoShadow.softLift,
                                ),
                                child: const Icon(
                                  Icons.replay_rounded,
                                  color: VinandiTheme.darkBg,
                                  size: 44,
                                ),
                              ),
                            );
                          }
                        },
                      ),

                      // Skip Next Control
                      GestureDetector(
                        onTap: () {
                          // Standard action placeholder
                        },
                        child: const Icon(
                          Icons.skip_next_rounded,
                          color: Colors.white,
                          size: 44,
                        ),
                      ),

                      // Loop Repeat Control Placeholder
                      const Icon(
                        Icons.repeat_rounded,
                        color: Colors.white60,
                        size: 26,
                      ),
                    ],
                  ),

                  const Spacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
