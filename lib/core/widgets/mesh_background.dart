import 'package:flutter/material.dart';
import '../di/service_locator.dart';
import '../services/playlist_service.dart';

/// Static by default. Only the gradient repaints when motion is requested.
class MeshBackground extends StatelessWidget {
  const MeshBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final settings = getIt<PlaylistService>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: ValueListenableBuilder<bool>(
            valueListenable: settings.animatedBackground,
            builder: (_, enabled, _) {
              if (reduced || !enabled) {
                return CustomPaint(painter: _Wash(dark, null));
              }
              return ValueListenableBuilder<double>(
                valueListenable: settings.meshSpeed,
                builder: (_, speed, _) => _MovingWash(dark, speed),
              );
            },
          ),
        ),
        child,
      ],
    );
  }
}

class _MovingWash extends StatefulWidget {
  const _MovingWash(this.dark, this.speed);
  final bool dark;
  final double speed;

  @override
  State<_MovingWash> createState() => _MovingWashState();
}

class _MovingWashState extends State<_MovingWash>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(vsync: this);

  @override
  void initState() {
    super.initState();
    _animate();
  }

  void _animate() {
    controller.repeat(
      reverse: true,
      period: Duration(milliseconds: (14000 / widget.speed.clamp(.1, 3)).round()),
    );
  }

  @override
  void didUpdateWidget(_MovingWash oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.speed != widget.speed) _animate();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _Wash(widget.dark, controller));
}

class _Wash extends CustomPainter {
  _Wash(this.dark, this.animation) : super(repaint: animation);
  final bool dark;
  final Animation<double>? animation;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation?.value ?? .25;
    final rect = Offset.zero & size;
    final gradient = LinearGradient(
      begin: Alignment(-1 + t, -1),
      end: Alignment(1 - t, 1),
      colors: dark
          ? const [Color(0xff193139), Color(0xff0f141b), Color(0xff211c21)]
          : const [Color(0xffe4f3ef), Color(0xfffaf8f5), Color(0xfff6ece2)],
      stops: const [0, .55, 1],
    );
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
  }

  @override
  bool shouldRepaint(_Wash oldDelegate) =>
      oldDelegate.dark != dark || oldDelegate.animation != animation;
}
