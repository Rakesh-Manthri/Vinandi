import 'package:flutter/material.dart';

class NeoShadow {
  static List<BoxShadow> getLiquidGlassShadow(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (isDark) {
      return [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 24,
          spreadRadius: 2,
          offset: const Offset(0, 12),
        ),
        BoxShadow(
          color: const Color(0xFF0C1013).withValues(alpha: 0.05),
          blurRadius: 12,
          spreadRadius: -2,
          offset: const Offset(4, 8),
        ),
        BoxShadow(
          color: Colors.white.withValues(alpha: 0.15),
          blurRadius: 16,
          spreadRadius: -4,
          offset: const Offset(-2, -2),
        ),
      ];
    } else {
      // Light Mode: High definition, slightly colored refraction shadows
      return [
        // Soft spread ambient shadow
        BoxShadow(
          color: const Color(0xFF5B6975).withValues(alpha: 0.06),
          blurRadius: 30,
          spreadRadius: 0,
          offset: const Offset(0, 16),
        ),
        // Sharp directional drop shadow to simulate thickness and lift
        BoxShadow(
          color: const Color(0xFF0C1013).withValues(alpha: 0.08),
          blurRadius: 14,
          spreadRadius: -3,
          offset: const Offset(5, 10),
        ),
        // Extreme edge micro shadow (creates the chiseled 3D depth directly under the highlight)
        BoxShadow(
          color: Colors.white.withValues(alpha: 0.6),
          blurRadius: 4,
          spreadRadius: -1,
          offset: const Offset(-2, -2),
        ),
      ];
    }
  }

  /// Simulates a light source throwing a soft shadow towards bottom-right 
  /// while maintaining a bright ambient presence. Perfect for the "Liquid Glass" look.
  static List<BoxShadow> get liquidGlassLift {
    return [
      // Soft ambient environment drop shadow
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.04),
        blurRadius: 24,
        spreadRadius: 2,
        offset: const Offset(0, 12),
      ),
      // Sharp directional depth definition shadow
      BoxShadow(
        color: const Color(0xFF0C1013).withValues(alpha: 0.05),
        blurRadius: 12,
        spreadRadius: -2,
        offset: const Offset(4, 8),
      ),
      // Inner glowing reflection effect simulated via backshadow
      BoxShadow(
        color: Colors.white.withValues(alpha: 0.15),
        blurRadius: 16,
        spreadRadius: -4,
        offset: const Offset(-2, -2),
      ),
    ];
  }

  static List<BoxShadow> get intenseLift {
    return [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.12),
        blurRadius: 40,
        spreadRadius: 2,
        offset: const Offset(0, 20),
      ),
      BoxShadow(
        color: const Color(0xFF0E8388).withValues(alpha: 0.06), // Colored glow leak
        blurRadius: 20,
        spreadRadius: 0,
        offset: const Offset(0, 4),
      ),
    ];
  }

  /// A gentle, subtle elevation shadow for default/non-playing states.
  /// Softer than `liquidGlassLift`, ideal for cards, buttons, and icons at rest.
  static List<BoxShadow> get softLift {
    return [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.06),
        blurRadius: 16,
        spreadRadius: 1,
        offset: const Offset(0, 6),
      ),
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.03),
        blurRadius: 8,
        spreadRadius: -1,
        offset: const Offset(2, 4),
      ),
    ];
  }
}