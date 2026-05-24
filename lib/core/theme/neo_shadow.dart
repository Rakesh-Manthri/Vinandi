import 'package:flutter/material.dart';

/// Provides pre-configured multi-layered shadows for depth
class NeoShadow {
  static List<BoxShadow> get softLift {
    return [
      // Wide, soft glow shadow
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.08),
        blurRadius: 30,
        spreadRadius: 0,
        offset: const Offset(0, 20),
      ),
      // Sharp, dark shadow for lift
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.05),
        blurRadius: 8,
        spreadRadius: 0,
        offset: const Offset(0, 4),
      ),
    ];
  }

  static List<BoxShadow> get intenseLift {
    return [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.15),
        blurRadius: 40,
        spreadRadius: 5,
        offset: const Offset(0, 30),
      ),
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.1),
        blurRadius: 15,
        spreadRadius: 0,
        offset: const Offset(0, 10),
      ),
    ];
  }

  static List<BoxShadow> get darkGlow {
    return [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.5),
        blurRadius: 50,
        spreadRadius: -10,
        offset: const Offset(0, 30),
      ),
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.3),
        blurRadius: 15,
        spreadRadius: 0,
        offset: const Offset(0, 10),
      ),
    ];
  }
}
