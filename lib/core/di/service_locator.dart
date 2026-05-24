import 'package:get_it/get_it.dart';
import 'package:audio_service/audio_service.dart';
import '../services/youtube_service.dart';

final getIt = GetIt.instance;

/// Setup dependency injection registry
void setupServiceLocator(AudioHandler handler) {
  getIt.registerSingleton<AudioHandler>(handler);
  getIt.registerLazySingleton<YouTubeService>(() => YouTubeService());
}
