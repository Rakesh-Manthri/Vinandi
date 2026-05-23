import '../models/track.dart';

const List<MusicTrack> sampleTracks = [
  MusicTrack(
    id: 'demo_local',
    title: 'SoundHelix Song 1',
    artist: 'SoundHelix',
    url: 'asset:///assets/music/demo.mp3',
    artUrl: 'https://picsum.photos/300/300?random=1',
    isAsset: true,
  ),
  MusicTrack(
    id: 'helix_2',
    title: 'SoundHelix Song 2',
    artist: 'SoundHelix',
    url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
    artUrl: 'https://picsum.photos/300/300?random=2',
    isAsset: false,
  ),
  MusicTrack(
    id: 'helix_3',
    title: 'SoundHelix Song 3',
    artist: 'SoundHelix',
    url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
    artUrl: 'https://picsum.photos/300/300?random=3',
    isAsset: false,
  ),
  MusicTrack(
    id: 'helix_4',
    title: 'SoundHelix Song 4',
    artist: 'SoundHelix',
    url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-4.mp3',
    artUrl: 'https://picsum.photos/300/300?random=4',
    isAsset: false,
  ),
];
