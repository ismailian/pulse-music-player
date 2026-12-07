import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

class Song {
  final int id, albumId, duration, added, year, track;
  final String uri, title, artist, album, path, genre;

  Song.fromMap(Map m)
    : id = m['id'] as int,
      albumId = m['albumId'] as int? ?? 0,
      duration = m['duration'] as int? ?? 0,
      added = m['added'] as int? ?? 0,
      year = m['year'] as int? ?? 0,
      track = m['track'] as int? ?? 0,
      uri = m['uri'] as String,
      title = (m['title'] as String?) ?? 'Unknown title',
      artist = _clean(m['artist'] as String?, 'Unknown artist'),
      album = _clean(m['album'] as String?, 'Unknown album'),
      path = (m['path'] as String?) ?? '',
      genre = (m['genre'] as String?)?.trim() ?? '';

  String get folder => topFolder(path);
}

String _clean(String? v, String fallback) => (v == null || v.isEmpty || v == '<unknown>') ? fallback : v;

const _channel = MethodChannel('pulse/media');

Future<List<Song>> querySongs() async {
  final raw = await _channel.invokeListMethod<Map>('songs') ?? const [];
  return raw.map(Song.fromMap).toList();
}

// shortcut: unbounded in-memory cache (~10-20 KB per cover); add an LRU if huge libraries run out of memory.
final _art = <String, Future<Uint8List?>>{};

/// Embedded cover art (JPEG bytes), loaded once per uri; null when the file has none.
Future<Uint8List?> loadArt(String uri) =>
    _art[uri] ??= _channel.invokeMethod<Uint8List>('art', {'uri': uri, 'size': 256}).catchError((_) => null);

/// "/storage/emulated/0/Music/Artist/x.mp3" -> "Music"; files at the storage root -> "Internal storage".
String topFolder(String path) {
  final m = RegExp(r'^/storage/(?:emulated/\d+|[^/]+)/(.*)$').firstMatch(path);
  final rest = (m?.group(1) ?? path).split('/').where((s) => s.isNotEmpty).toList();
  return rest.length > 1 ? rest.first : 'Internal storage';
}

/// Wraps text in a Unicode first-strong isolate so RTL names don't reorder surrounding text.
String iso(String s) => '\u2068$s\u2069';

String songCount(int n) => n == 1 ? '1 song' : '$n songs';

String fmt(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

class LyricLine {
  final Duration? time;
  final String text;
  const LyricLine(this.time, this.text);
}

/// Parses LRC ("[01:02.50]text", several tags per line allowed). Lines without tags become unsynced lines.
List<LyricLine> parseLrc(String src) {
  final tag = RegExp(r'\[(\d+):(\d+(?:[.:]\d+)?)\]');
  final synced = <LyricLine>[], plain = <LyricLine>[];
  for (final line in const LineSplitter().convert(src)) {
    final tags = tag.allMatches(line).toList();
    final text = line.replaceAll(tag, '').trim();
    if (tags.isEmpty) {
      // Skip metadata tags like [ar:Artist].
      if (text.isNotEmpty && !RegExp(r'^\[\w+:.*\]$').hasMatch(line.trim())) plain.add(LyricLine(null, text));
      continue;
    }
    for (final t in tags) {
      final secs = double.parse(t.group(2)!.replaceAll(':', '.'));
      synced.add(LyricLine(Duration(minutes: int.parse(t.group(1)!), milliseconds: (secs * 1000).round()), text));
    }
  }
  synced.sort((a, b) => a.time!.compareTo(b.time!));
  return synced.isNotEmpty ? synced : plain;
}

/// Index of the line playing at [pos], or -1 before the first line.
int currentLine(List<LyricLine> lines, Duration pos) {
  var i = -1;
  for (var k = 0; k < lines.length && lines[k].time != null && lines[k].time! <= pos; k++) {
    i = k;
  }
  return i;
}

/// Sidecar .lrc/.txt first, then lyrics embedded in an ID3v2 USLT frame.
Future<List<LyricLine>> loadLyrics(Song s) async {
  final base = s.path.replaceFirst(RegExp(r'\.[^./]+$'), '');
  for (final ext in ['.lrc', '.txt']) {
    try {
      final f = File('$base$ext');
      if (await f.exists()) return parseLrc(await f.readAsString());
    } catch (_) {} // scoped storage may deny non-media files
  }
  try {
    final text = readUslt(File(s.path));
    if (text != null) return parseLrc(text);
  } catch (_) {}
  return const [];
}

String? readUslt(File f) {
  final raf = f.openSync();
  try {
    final h = raf.readSync(10);
    if (h.length < 10 || h[0] != 0x49 || h[1] != 0x44 || h[2] != 0x33) return null; // "ID3"
    final ver = h[3];
    final size = _syncsafe(h, 6);
    return findUslt(raf.readSync(size), ver);
  } finally {
    raf.closeSync();
  }
}

String? findUslt(Uint8List tag, int ver) {
  var p = 0;
  while (p + 10 <= tag.length && tag[p] != 0) {
    final id = String.fromCharCodes(tag.sublist(p, p + 4));
    final len = ver >= 4 ? _syncsafe(tag, p + 4) : ByteData.sublistView(tag, p + 4, p + 8).getUint32(0);
    final start = p + 10, end = start + len;
    if (len <= 0 || end > tag.length) return null;
    if (id == 'USLT' && len > 4) {
      final enc = tag[start];
      final body = tag.sublist(start + 4, end); // skip encoding + 3-byte language
      final wide = enc == 1 || enc == 2;
      var i = 0; // skip the content descriptor up to its terminator
      if (wide) {
        while (i + 1 < body.length && !(body[i] == 0 && body[i + 1] == 0)) {
          i += 2;
        }
        i += 2;
      } else {
        while (i < body.length && body[i] != 0) {
          i++;
        }
        i += 1;
      }
      return i <= body.length ? _decode(body.sublist(i), enc) : null;
    }
    p = end;
  }
  return null;
}

int _syncsafe(List<int> b, int o) => (b[o] << 21) | (b[o + 1] << 14) | (b[o + 2] << 7) | b[o + 3];

String _decode(Uint8List b, int enc) {
  if (enc == 0) return latin1.decode(b);
  if (enc == 3) return utf8.decode(b, allowMalformed: true);
  var big = enc == 2, i = 0;
  if (b.length >= 2 && b[0] == 0xFF && b[1] == 0xFE) {
    big = false;
    i = 2;
  } else if (b.length >= 2 && b[0] == 0xFE && b[1] == 0xFF) {
    big = true;
    i = 2;
  }
  final units = <int>[];
  for (; i + 1 < b.length; i += 2) {
    units.add(big ? (b[i] << 8) | b[i + 1] : (b[i + 1] << 8) | b[i]);
  }
  return String.fromCharCodes(units).replaceAll('\u0000', '');
}
