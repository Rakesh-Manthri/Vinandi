import 'package:youtube_explode_dart/youtube_explode_dart.dart';

void main() async {
  final yt = YoutubeExplode();
  var manifest = await yt.videos.streamsClient.getManifest('dQw4w9WgXcQ');
  var sorted = manifest.audioOnly.sortByBitrate();
  print('Type: ${sorted.runtimeType}');
  yt.close();
}