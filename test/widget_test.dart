import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:audio_service/audio_service.dart';
import 'package:vinandi/main.dart';
import 'package:vinandi/core/di/service_locator.dart';
import 'package:vinandi/core/services/audio_handler.dart';
import 'package:vinandi/core/services/playlist_service.dart';
import 'package:vinandi/core/services/youtube_service.dart';
import 'package:vinandi/core/services/download_service.dart';
import 'package:vinandi/core/models/track.dart';

class MockPlaylistService extends PlaylistService {
  @override
  Future<void> init() async {}

  @override
  List<MusicTrack> getKeepListening() => [];

  @override
  List<MusicTrack> getQuickPicks() => [];

  @override
  List<MusicTrack> getFullHistory() => [];
}

class MockYouTubeService extends YouTubeService {
  @override
  Future<List<MusicTrack>> getLatestReleases() async => [];

  @override
  Future<List<MusicAlbum>> getPopularAlbums() async => [];

  @override
  Future<List<MusicTrack>> getTrendingSongs() async => [];

  @override
  Future<Map<String, dynamic>> getHomeFeed() async => {'chips': [], 'sections': []};
}

class MockDownloadService extends DownloadService {
  @override
  Future<List<MusicTrack>> getDownloadedTracks() async => [];
}

class MockAudioHandler extends MyAudioHandler {
  @override
  Future<void> playTrack(MusicTrack track) async {}
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();

    const channels = [
      'com.ryanheise.just_audio',
      'com.ryanheise.just_audio.methods',
      'com.ryanheise.audio_session',
    ];

    for (final channelName in channels) {
      final channel = MethodChannel(channelName);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (methodCall) async {
        if (methodCall.method == 'init') {
          final id = methodCall.arguments['id'] as String?;
          if (id != null) {
            final playerChannel = MethodChannel('com.ryanheise.just_audio.methods.$id');
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                .setMockMethodCallHandler(playerChannel, (playerCall) async {
              return {};
            });
          }
          return {};
        }
        return {};
      });
    }
  });

  setUp(() async {
    await getIt.reset();

    getIt.registerSingleton<PlaylistService>(MockPlaylistService());
    getIt.registerSingleton<YouTubeService>(MockYouTubeService());
    getIt.registerSingleton<DownloadService>(MockDownloadService());
    getIt.registerSingleton<AudioHandler>(MockAudioHandler());
  });

  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const VinandiApp());
    expect(find.byType(VinandiApp), findsOneWidget);
  });
}
