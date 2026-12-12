import 'package:flutter_test/flutter_test.dart';
import 'package:vinandi/core/models/track.dart';
import 'package:vinandi/core/services/audio_handler.dart';
import 'package:vinandi/core/services/youtube_service.dart';

void main() {
  test('legacy data retains its library id across provider mapping', () {
    final track = MusicTrack.fromJson({
      'id': 'original',
      'isYouTube': true,
      'url': 'https://youtu.be/video',
    });
    final restored = track.toMediaItem().toMusicTrack();
    expect(restored.provider, 'youtube');
    expect(restored.sourceId, 'video');
    expect(restored.id, 'original');
    expect(MusicTrack.fromJson({'url': '/a.mp3'}).provider, 'local');
  });
  test('catalog keeps browse links separate from playable songs', () {
    final service = YouTubeService();
    final sections = [
      {
        'contents': [
          {
            'title': 'Record',
            'endpoint': {'browseId': 'record'},
          },
          {
            'title': 'Song',
            'videoId': 'video',
            'artists': [
              {
                'name': 'Artist',
                'endpoint': {'browseId': 'artist'},
              },
            ],
            'album': {
              'name': 'Record',
              'endpoint': {'browseId': 'record'},
            },
          },
        ],
      },
    ];
    final track = service.tracksFromMusicSections(sections).single;
    expect(service.collections(sections).single.id, track.albumId);
    expect(track.artistId, 'artist');
    expect(track.isYouTube, isTrue);
  });
}
