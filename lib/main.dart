import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'features/navigation/navigation_shell.dart';
import 'core/theme/app_theme.dart';
import 'core/di/service_locator.dart';
import 'core/services/audio_handler.dart';
import 'core/services/playlist_service.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'core/services/listening.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  final listening = Listening(
    await Hive.openBox('LISTENING'),
    await Hive.openBox('PENDING_LISTENS'),
  );
  getIt.registerSingleton<Listening>(listening);
  await listening.init();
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
  await getIt<PlaylistService>().init();
  VinandiTheme.themeModeNotifier.value =
      getIt<PlaylistService>().darkTheme ? ThemeMode.dark : ThemeMode.light;

  // Android only publishes EQ parameters after the first audio source loads.
  unawaited(handler.initAudioEffects());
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
