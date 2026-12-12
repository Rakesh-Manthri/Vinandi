import 'package:flutter_test/flutter_test.dart';
import 'package:vinandi/core/services/youtube_service.dart';

void main() {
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
