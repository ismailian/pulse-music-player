import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pulse/media.dart';

void main() {
  test('topFolder groups by first folder under storage root', () {
    expect(topFolder('/storage/emulated/0/Music/Vera Kai/a.mp3'), 'Music');
    expect(topFolder('/storage/1A2B-3C4D/Downloads/b.flac'), 'Downloads');
    expect(topFolder('/storage/emulated/0/c.mp3'), 'Internal storage');
  });

  test('parseLrc handles multiple tags, metadata and sorting', () {
    final l = parseLrc('[ar:Someone]\n[00:12.50]Second\n[00:01.00][00:20]Hook\n');
    expect(l.map((e) => e.text), ['Hook', 'Second', 'Hook']);
    expect(l[1].time, const Duration(seconds: 12, milliseconds: 500));
    expect(currentLine(l, const Duration(seconds: 13)), 1);
    expect(currentLine(l, Duration.zero), -1);
  });

  test('parseLrc keeps unsynced text', () {
    final l = parseLrc('Line one\n\nLine two');
    expect(l.map((e) => e.text), ['Line one', 'Line two']);
    expect(l.first.time, isNull);
  });

  test('findUslt reads UTF-8 and UTF-16 lyrics frames (ID3v2.3)', () {
    Uint8List frame(int enc, List<int> body) {
      final data = [enc, ...ascii.encode('eng'), ...body];
      final len = ByteData(4)..setUint32(0, data.length);
      return Uint8List.fromList([...ascii.encode('USLT'), ...len.buffer.asUint8List(), 0, 0, ...data]);
    }

    expect(findUslt(frame(3, [0, ...utf8.encode('[00:01]Héllo')]), 3), '[00:01]Héllo');
    // UTF-16 with BOM: empty descriptor (FF FE 00 00), then "Hi".
    expect(findUslt(frame(1, [0xFF, 0xFE, 0, 0, 0xFF, 0xFE, 0x48, 0, 0x69, 0]), 3), 'Hi');
  });
}
