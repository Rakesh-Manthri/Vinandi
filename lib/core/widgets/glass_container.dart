import 'package:flutter/material.dart';


class GlassContainer extends StatelessWidget {
  final Widget child;
  final double? opacity;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final List<BoxShadow>? shadows;
  final List<Color>? internalRefractionColors;
  final double? borderWidth;
  final Color? borderColor;

  const GlassContainer({
    super.key,
    required this.child,
    this.opacity,
    this.borderRadius = const BorderRadius.all(Radius.circular(24.0)),
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.shadows,
    this.internalRefractionColors,
    this.borderWidth,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // A tinted surface avoids an offscreen blur pass for every scrolling row.
    final surface = isDark ? const Color(0xff171e24) : const Color(0xfffffdfa);
    final ink = isDark ? Colors.white : const Color(0xff473225);
    final tint = (opacity ?? .1).clamp(0.0, .4);
    return Container(
      margin: margin,
      width: width,
      height: height,
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: shadows,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: internalRefractionColors ?? [
            Color.alphaBlend(ink.withValues(alpha: tint * .44), surface),
            surface,
          ],
        ),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: borderRadius,
        border: Border.all(
          color: borderColor ?? ink.withValues(alpha: .10),
          width: borderWidth ?? .8,
          strokeAlign: BorderSide.strokeAlignInside,
        ),
      ),
      child: child,
    );
  }
}
