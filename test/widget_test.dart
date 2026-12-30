import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vinandi/features/player/now_playing_screen.dart';
import 'package:vinandi/core/models/position_data.dart';
import 'package:vinandi/core/widgets/mesh_background.dart';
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
  bool isFavorite(MusicTrack track) =>
      favoritesNotifier.value.any((song) => song.id == track.id);

  @override
  List<Map<String, dynamic>> getSearchHistory({String? filter}) => [];


  @override
  Future<void> logPlayedTrack(MusicTrack track) async {}
  @override
  Future<void> init() async {}

  @override
  List<MusicTrack> getKeepListening() => [];

  @override
  List<MusicTrack> getQuickPicks() => [];
  @override
  List<MusicTrack> getForgottenFavorites() => [];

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
  Future<Map<String, dynamic>> getHomeFeed() async => {
    'chips': [],
    'sections': [],
  };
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
            if (methodCall.method == 'setActive') return true;
            if (methodCall.method == 'init') {
              final id = methodCall.arguments['id'] as String?;
              if (id != null) {
                final messenger = TestDefaultBinaryMessengerBinding
                    .instance
                    .defaultBinaryMessenger;
                final events = 'com.ryanheise.just_audio.events.$id';
                for (final name in [
                  events,
                  'com.ryanheise.just_audio.data.$id',
                ]) {
                  messenger.setMockMethodCallHandler(
                    MethodChannel(name),
                    (call) async => null,
                  );
                }
                final playerChannel = MethodChannel(
                  'com.ryanheise.just_audio.methods.$id',
                );
                TestDefaultBinaryMessengerBinding
                    .instance
                    .defaultBinaryMessenger
                    .setMockMethodCallHandler(playerChannel, (
                      playerCall,
                    ) async {
                      if (playerCall.method == 'load') {
                        await messenger.handlePlatformMessage(
                          events,
                          const StandardMethodCodec().encodeSuccessEnvelope({
                            'processingState': 3,
                            'updatePosition': 0,
                            'updateTime': DateTime.now().millisecondsSinceEpoch,
                            'bufferedPosition': 0,
                            'duration': 30000000,
                            'currentIndex': 0,
                          }),
                          null,
                        );
                        return {'duration': 30000000};
                      }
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

  test(
    'duplicate queue entries retain identity through shuffle and deletion',
    () async {
      final handler = getIt<AudioHandler>() as MyAudioHandler;
      const track = MusicTrack(
        id: 'a',
        title: 'Song',
        artist: 'Artist',
        url: '/a.mp3',
        artUrl: '',
      );
      await handler.playTracks([track, track, track]);
      expect(handler.failure.value, isNull);
      final initial = handler.queue.value
          .map((item) => item.extras!['entry'])
          .toList();
      expect(initial.toSet(), hasLength(3));
      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      await handler.playNext(track.toMediaItem());
      expect(handler.queue.value[1].extras!['entry'], isNot(isIn(initial)));
      await handler.removeQueueItemAt(1);
      await handler.setShuffleMode(AudioServiceShuffleMode.none);
      expect(handler.queue.value.map((item) => item.extras!['entry']), initial);
      await handler.clearUpcoming();
      expect(handler.queue.value, hasLength(1));
      await handler.player.dispose();
    },
  );

  test(
    'Android Auto browses a named playlist and resolves selected tracks',
    () async {
      final library = getIt<PlaylistService>();
      final handler = getIt<AudioHandler>() as MyAudioHandler;
      const song = MusicTrack(
        id: 'a/b',
        title: 'Example',
        artist: 'Artist',
        url: '/a.mp3',
        artUrl: '',
      );
      library.playlistsNotifier.value = {
        'Mix / 1': [song],
      };
      final playlist = (await handler.getChildren('playlists')).single;
      expect(playlist.playable, isFalse);
      final track = (await handler.getChildren(playlist.id)).single;
      await handler.playFromMediaId(track.id);
      expect(handler.mediaItem.value?.id, song.id);
      await handler.player.dispose();
    },
  );

  testWidgets('idle background respects system reduced motion', (tester) async {
    final settings = getIt<PlaylistService>();
    Widget background(bool reduced) => MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: const Directionality(
        textDirection: TextDirection.ltr,
        child: MeshBackground(child: SizedBox.expand()),
      ),
    );
    await tester.pumpWidget(background(false));
    expect(tester.binding.transientCallbackCount, 0);
    settings.animatedBackground.value = true;
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(background(true));
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('player fits compact phones and landscape', (tester) async {
    final handler = getIt<AudioHandler>() as MyAudioHandler;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final size in [const Size(320, 568), const Size(740, 340)]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(MaterialApp(
        home: NowPlayingScreen(
          player: handler.player,
          track: const MusicTrack(
            id: 'a', title: 'Long song title with additional details',
            artist: 'Artist', url: '/a.mp3', artUrl: '',
          ),
          positionDataStream: Stream.value(PositionData(
            Duration.zero, Duration.zero, const Duration(minutes: 3),
          )),
        ),
      ));
      await tester.pump();
      expect(find.text('Lyrics'), findsOneWidget);
      expect(find.text('Queue'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const VinandiApp());
    expect(find.byType(VinandiApp), findsOneWidget);
  });
}
