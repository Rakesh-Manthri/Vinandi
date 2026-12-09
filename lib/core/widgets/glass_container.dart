import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/neo_shadow.dart'; // Make sure to import your shadow file

class GlassContainer extends StatelessWidget {
  final Widget child;
  final double blur;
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
    this.blur = 30.0, // Thicker blur mimics high-end fluid glass blocks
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

    // 1. CONFIGURING BORDER REFLECTION GRADIENTS
    // Light mode needs an aggressive white specular peak paired with a dark anchoring stop.
    final borderGradient = isDark
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.60), // Top-left light catch
              Colors.white.withValues(alpha: 0.20),
              Colors.white.withValues(alpha: 0.05),
              const Color(0xFFC59B6C).withValues(alpha: 0.15), // Subtle gold reflection
              Colors.white.withValues(alpha: 0.25),
            ],
            stops: const [0.0, 0.3, 0.6, 0.8, 1.0],
          )
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.95), // Ultra-bright reflection for light mode
              Colors.white.withValues(alpha: 0.40),
              const Color(0xFF0C1013).withValues(alpha: 0.07), // Dark accent rim for depth definition
              const Color(0xFF0E8388).withValues(alpha: 0.12), // Teal color bleeding at the bottom corner
              Colors.white.withValues(alpha: 0.50),
            ],
            stops: const [0.0, 0.2, 0.5, 0.75, 1.0],
          );

    // 2. CONFIGURING INTERNAL RADIAL GLASS TINTS (Chromatic Aberration)
    final double activeOpacity = opacity ?? (isDark ? 0.12 : 0.50);
    final defaultRefraction = isDark
        ? [
            Colors.white.withValues(alpha: activeOpacity),
            Colors.white.withValues(alpha: (opacity != null) ? activeOpacity * 1.33 : 0.16),
            const Color(0xFFFF2E93).withValues(alpha: 0.03), // Brand pink leak
            const Color(0xFF0E8388).withValues(alpha: 0.03), // Brand teal leak
            Colors.white.withValues(alpha: activeOpacity),
          ]
        : [
            Colors.white.withValues(alpha: activeOpacity), // Thicker milky white body for light mode
            Colors.white.withValues(alpha: (opacity != null) ? activeOpacity * 0.5 : 0.25),
            const Color(0xFFF7F4EB).withValues(alpha: 0.30), // Warm ivory structural hue
            const Color(0xFFC59B6C).withValues(alpha: 0.05), // Gold leak
            Colors.white.withValues(alpha: (opacity != null) ? activeOpacity * 1.1 : 0.55),
          ];

    return Container(
      margin: margin,
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        // Fetches your adaptive directional shadows automatically
        boxShadow: shadows ?? NeoShadow.getLiquidGlassShadow(context),
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: CustomPaint(
            painter: GlassBorderPainter(
              borderRadius: borderRadius,
              strokeWidth: borderWidth ?? 1.8,
              gradient: borderColor != null
                  ? LinearGradient(colors: [borderColor!, borderColor!])
                  : borderGradient,
            ),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: internalRefractionColors ?? defaultRefraction,
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom painter to cleanly draw a 3D-simulated gradient rim over rounded shapes
class GlassBorderPainter extends CustomPainter {
  final BorderRadius borderRadius;
  final double strokeWidth;
  final Gradient gradient;

  GlassBorderPainter({
    required this.borderRadius,
    required this.strokeWidth,
    required this.gradient,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Paint paint = Paint()
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..shader = gradient.createShader(rect);

    final RRect rrect = borderRadius.toRRect(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant GlassBorderPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.gradient != gradient;
  }
}