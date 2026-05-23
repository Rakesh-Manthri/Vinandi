import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'features/navigation/navigation_shell.dart';
import 'core/theme/app_theme.dart';
import 'core/di/service_locator.dart';
import 'core/services/audio_handler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final handler = await AudioService.init(
    builder: () => MyAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.vinandi.app.channel.audio',
      androidNotificationChannelName: 'Audio playback',
      androidNotificationOngoing: true,
      androidShowNotificationBadge: true,
    ),
  );

  setupServiceLocator(handler);

  runApp(const VinandiApp());
}

class VinandiApp extends StatelessWidget {
  const VinandiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: VinandiTheme.themeModeNotifier,
      builder: (context, themeMode, child) {
        return MaterialApp(
          title: 'Vinandi',
          debugShowCheckedModeBanner: false,
          theme: VinandiTheme.lightTheme,
          darkTheme: VinandiTheme.darkTheme,
          themeMode: themeMode,
          home: const NavigationShell(),
        );
      },
    );
  }
}
