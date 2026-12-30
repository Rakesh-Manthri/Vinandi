import 'package:flutter_test/flutter_test.dart';
import 'package:vinandi/features/player/lyrics.dart';

void main() {
  test('active line follows exact boundaries, backwards seeks and plain text', () {
    final lines = parseLyrics('[00:01]A\n[00:02]B\n[00:04]C');
    expect(activeCue(lines, const Duration(seconds: 4)), 2);
    expect(activeCue(lines, const Duration(milliseconds: 1999)), 0);
    expect(activeCue(lines, Duration.zero), -1);
    expect(activeCue(parseLyrics('plain'), const Duration(seconds: 4)), -1);
  });
  test('LRC preserves repeated lines and word tags in time order', () {
    final lines = parseLyrics(
      '[ar:test]\n[00:04.00][00:01.25]<00:01.25>Hello\n[00:03]World',
    );
    expect(lines.map((l) => l.time!.inMilliseconds), [1250, 3000, 4000]);
    expect(lines.first.text, '<00:01.25>Hello');
    expect(parseLyrics('one\ntwo').last.time, isNull);
  });
}
