import 'package:flutter/material.dart';

/// Design tokens and themes for Vinandi, inspired by the brand logo.
class VinandiTheme {
  // Theme management notifier
  static final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier<ThemeMode>(ThemeMode.dark);

  static void toggleTheme() {
    themeModeNotifier.value = 
        themeModeNotifier.value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }

  // Brand colors extracted from the logo
  static const Color darkBg = Color(0xFF0C1013);      // Deep slate charcoal from logo text
  static const Color lightBg = Color(0xFFFAF8F5);     // Off-white/cream background of logo
  
  static const Color gold = Color(0xFFC59B6C);        // Left/mid-left gold gradient of the soundwave
  static const Color teal = Color(0xFF0E8388);        // Right teal gradient of the soundwave
  static const Color deepTeal = Color(0xFF2E4F4F);    // Deep dark teal transition
  static const Color ivory = Color(0xFFF7F4EB);       // Warm ivory/cream accent
  static const Color pink = Color(0xFFFF2E93);        // Vibrant premium pink

  // Additional brand cohesive colors
  static const Color darkCard = Color(0xFF13191E);    // Secondary dark container background
  static const Color lightCard = Color(0xFFF3ECE0);   // Secondary light container background (warmer cream)
  static const Color slateGrey = Color(0xFF5B6975);   // Soft neutral grey for inactive states
  static const Color offWhite = Color(0xFFEADBC8);    // Warm sand/beige color

  // A brand cohesive accent gradient
  static const List<Color> brandGradient = [
    gold,
    pink,
    teal,
  ];

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBg,
      primaryColor: gold,
      colorScheme: const ColorScheme.dark(
        primary: gold,
        secondary: pink,
        surface: darkBg,
        onPrimary: darkBg,
        onSecondary: Colors.white,
        onSurface: Colors.white,
      ),
      fontFamily: 'Inter',
      sliderTheme: SliderThemeData(
        activeTrackColor: gold,
        inactiveTrackColor: gold.withValues(alpha: 0.2),
        thumbColor: gold,
        overlayColor: gold.withValues(alpha: 0.15),
        trackHeight: 4.0,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 16.0),
      ),
      iconTheme: IconThemeData(color: Colors.white.withValues(alpha: 0.9)),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBg,
      primaryColor: gold,
      colorScheme: const ColorScheme.light(
        primary: gold,
        secondary: pink,
        surface: lightBg,
        onPrimary: lightBg,
        onSecondary: darkBg,
        onSurface: darkBg,
      ),
      fontFamily: 'Inter',
      sliderTheme: SliderThemeData(
        activeTrackColor: gold,
        inactiveTrackColor: gold.withValues(alpha: 0.2),
        thumbColor: gold,
        overlayColor: gold.withValues(alpha: 0.15),
        trackHeight: 4.0,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 16.0),
      ),
      iconTheme: IconThemeData(color: darkBg.withValues(alpha: 0.9)),
    );
  }
}
