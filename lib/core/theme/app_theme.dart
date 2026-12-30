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

  static final ThemeData darkTheme = _build(Brightness.dark);
  static final ThemeData lightTheme = _build(Brightness.light);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      brightness: brightness,
      seedColor: teal,
    ).copyWith(
      primary: dark ? const Color(0xfff0c48f) : const Color(0xff794712),
      onPrimary: dark ? darkBg : Colors.white,
      secondary: dark ? const Color(0xff82dccb) : const Color(0xff00695c),
      onSecondary: dark ? darkBg : Colors.white,
      surface: dark ? darkBg : lightBg,
      onSurface: dark ? const Color(0xfff5f5f4) : darkBg,
      surfaceContainerHigh: dark ? const Color(0xff222b33) : Colors.white,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      primaryColor: scheme.primary,
      textTheme: base.textTheme.copyWith(
        headlineMedium: base.textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700, letterSpacing: -.8,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        elevation: 0,
        indicatorColor: scheme.primary.withValues(alpha: .18),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: scheme.onSurface),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.primary.withValues(alpha: .2),
        thumbColor: scheme.primary,
        trackHeight: 4,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      ),
    );
  }
}
