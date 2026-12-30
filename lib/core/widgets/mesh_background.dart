import 'package:flutter/material.dart';
import 'dart:math';
import '../di/service_locator.dart';
import '../services/playlist_service.dart';
import '../theme/app_theme.dart';

/// A dynamic mesh background using radial gradients
class MeshBackground extends StatefulWidget {
  final Widget child;

  const MeshBackground({super.key, required this.child});

  @override
  State<MeshBackground> createState() => _MeshBackgroundState();
}

class _MeshBackgroundState extends State<MeshBackground>
    with SingleTickerProviderStateMixin {
  final speed = getIt<PlaylistService>().meshSpeed;
  late AnimationController _controller;
  void updateSpeed() {
    _controller.duration = Duration(
      milliseconds: (10000 / speed.value).round(),
    );
    _controller.repeat(reverse: true);
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
    speed.addListener(updateSpeed);
    updateSpeed();
  }

  @override
  void dispose() {
    speed.removeListener(updateSpeed);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? VinandiTheme.darkBg : VinandiTheme.lightBg;
    final tealOpacity = isDark ? 0.35 : 0.15;
    final goldOpacity = isDark ? 0.3 : 0.18;
    final ivoryOpacity = isDark ? 0.15 : 0.25;
    final pinkOpacity = isDark ? 0.25 : 0.12;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // We use sine waves based on the animation value to gently move the gradient centers
        final t = _controller.value * 2 * pi;

        return Container(
          decoration: BoxDecoration(
            color: baseColor, // Dynamic background color
          ),
          child: Stack(
            children: [
              // Teal blob from logo
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(sin(t) * 0.8, cos(t) * -0.5),
                      radius: 1.5,
                      colors: [
                        VinandiTheme.teal.withValues(alpha: tealOpacity),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              // Pink blob (Vibrant brand pink accent)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(cos(t) * -0.7, sin(t + pi / 4) * -0.6),
                      radius: 1.3,
                      colors: [
                        VinandiTheme.pink.withValues(alpha: pinkOpacity),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              // Gold blob from logo
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(cos(t + pi / 2) * 0.6, sin(t) * 0.8),
                      radius: 1.2,
                      colors: [
                        VinandiTheme.gold.withValues(alpha: goldOpacity),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              // Ivory blob from logo (subtle glowing warmth)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(
                        sin(t + pi) * 0.5,
                        cos(t - pi / 2) * 0.9,
                      ),
                      radius: 1.0,
                      colors: [
                        VinandiTheme.ivory.withValues(alpha: ivoryOpacity),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              widget.child,
            ],
          ),
        );
      },
      child: widget.child,
    );
  }
}
