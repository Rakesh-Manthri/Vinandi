import 'package:flutter/material.dart';

/// Keep small covers out of the full-resolution image cache.
class Artwork extends StatelessWidget {
  const Artwork(this.url, {super.key, required this.size, this.radius = 10});

  final String url;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget fallback() => ColoredBox(
      color: colors.surfaceContainerHighest,
      child: Icon(Icons.music_note_rounded, size: size * .46, color: colors.primary),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.square(
        dimension: size,
        child: url.isEmpty
            ? fallback()
            : Image.network(
                url,
                fit: BoxFit.cover,
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                    .ceil().clamp(1, 1080).toInt(),
                errorBuilder: (_, _, _) => fallback(),
              ),
      ),
    );
  }
}
