import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'media.dart';

final app = AppState();

const _widget = MethodChannel('pulse/widget');

const accents = {'Lime': Color(0xFFC6F432), 'Pink': Color(0xFFFF4FA3), 'Cyan': Color(0xFF3DDCFF), 'Amber': Color(0xFFFFB224)};

enum Kind { album, artist, playlist, folder, genre }

class Collection {
  final Kind kind;
  final String title, subtitle;
  final List<Song> songs;
  const Collection(this.kind, this.title, this.subtitle, this.songs);
}

class AppState extends ChangeNotifier {
  late SharedPreferences _p;
  final eq = AndroidEqualizer();
  late final player = AudioPlayer(audioPipeline: AudioPipeline(androidAudioEffects: [eq]));

  List<Song> _all = [];
  bool loaded = false, scanning = false, permissionDenied = false, onboarded = false;
  Set<String> excluded = {};
  bool skipShort = true, gapless = true, shuffleOn = false;
  int crossfade = 4;
  Color accent = accents['Lime']!;
  DateTime? lastScan;
  List<String> recents = [];
  Map<String, List<int>> playlists = {};
  Set<int> liked = {};
  int shellTab = 0, libraryTab = 0;

  /// Mirrors the player's audio source list, same order.
  List<Song> queue = [];

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    onboarded = _p.getBool('onboarded') ?? false;
    excluded = (_p.getStringList('excluded') ?? []).toSet();
    skipShort = _p.getBool('skipShort') ?? true;
    gapless = _p.getBool('gapless') ?? true;
    crossfade = _p.getInt('crossfade') ?? 4;
    accent = Color(_p.getInt('accent') ?? accent.toARGB32());
    final ls = _p.getInt('lastScan');
    lastScan = ls == null ? null : DateTime.fromMillisecondsSinceEpoch(ls);
    recents = _p.getStringList('recents') ?? [];
    liked = (_p.getStringList('liked') ?? []).map(int.parse).toSet();
    playlists = (jsonDecode(_p.getString('playlists') ?? '{}') as Map).map((k, v) => MapEntry(k as String, (v as List).cast<int>()));
    eq.setEnabled(_p.getBool('eq') ?? false);
    player.currentIndexStream.listen((_) => notifyListeners());
    player.playingStream.listen((_) => notifyListeners());
    player.loopModeStream.listen((_) => notifyListeners());
    if (onboarded) {
      await scan();
      await _restore();
    }
    // Attached after the restore so the empty startup queue never overwrites the saved one.
    player.sequenceStream.listen((seq) => _p.setStringList('queue', [for (final x in seq) (x.tag as MediaItem).id]));
    player.currentIndexStream.listen((_) {
      if (current case final s?) _p.setString('current', '${s.id}');
      _p.setInt('position', player.position.inMilliseconds);
      _pushWidget();
    });
    player.playingStream.listen((on) {
      if (!on) _p.setInt('position', player.position.inMilliseconds);
      _pushWidget();
    });
    // Set last: widget taps that started the app wait in Flutter's channel buffer until now.
    _widget.setMethodCallHandler((call) async => _widgetAction(call.method));
  }

  /// Reloads the last queue (paused) so the widget and mini player resume where you left off.
  Future<void> _restore() async {
    final byId = {for (final s in songs) '${s.id}': s};
    final list = [for (final id in _p.getStringList('queue') ?? <String>[]) ?byId[id]];
    if (list.isEmpty) return;
    final i = list.indexWhere((s) => '${s.id}' == _p.getString('current'));
    queue = list;
    try {
      await player.setAudioSources(
        list.map(_source).toList(),
        initialIndex: max(i, 0),
        initialPosition: i < 0 ? Duration.zero : Duration(milliseconds: _p.getInt('position') ?? 0),
      );
    } catch (_) {
      queue = [];
    }
  }

  void _widgetAction(String action) {
    if (queue.isEmpty) {
      if (action == 'toggle') playList(songs, shuffle: true);
    } else if (action == 'prev') {
      previous();
    } else if (action == 'next') {
      player.seekToNext();
    } else {
      togglePlay();
    }
  }

  void _pushWidget() => _widget.invokeMethod('update', {
    'title': current?.title,
    'artist': current?.artist,
    'playing': player.playing,
    'accent': accent.toARGB32().toSigned(32),
  }).ignore();

  // ---------- library ----------

  List<Song> get songs => _all.where((s) => !excluded.contains(s.folder) && !(skipShort && s.duration < 30000)).toList();

  /// Folder -> file count, over every file found (exclusions shown as unchecked).
  Map<String, int> get folderCounts {
    final m = <String, int>{};
    for (final s in _all) {
      m[s.folder] = (m[s.folder] ?? 0) + 1;
    }
    return Map.fromEntries(m.entries.toList()..sort((a, b) => b.value.compareTo(a.value)));
  }

  int get foundCount => _all.length;

  /// Folder of the file the scan animation is "reading" at progress [t] (0..1).
  String songsForProgress(double t) {
    final s = _all[min((_all.length * t).floor(), _all.length - 1)];
    return s.path.replaceFirst(RegExp(r'^/storage/(?:emulated/\d+|[^/]+)'), '').replaceFirst(RegExp(r'/[^/]*$'), '');
  }

  Future<void> scan() async {
    scanning = true;
    notifyListeners();
    final perm = await (Platform.isAndroid ? _requestAudio() : Future.value(true));
    permissionDenied = !perm;
    if (perm) {
      try {
        _all = await querySongs();
      } catch (_) {
        _all = [];
      }
      lastScan = DateTime.now();
      _p.setInt('lastScan', lastScan!.millisecondsSinceEpoch);
      Permission.notification.request().ignore(); // for the playback notification; optional, fails headless
    }
    scanning = false;
    loaded = true;
    notifyListeners();
  }

  Future<bool> _requestAudio() async {
    // READ_MEDIA_AUDIO on Android 13+, READ_EXTERNAL_STORAGE below.
    // Check first: request() needs an activity, and the widget can start the app without one.
    if (await Permission.audio.isGranted || await Permission.storage.isGranted) return true;
    final a = await Permission.audio.request();
    if (a.isGranted) return true;
    return (await Permission.storage.request()).isGranted;
  }

  void notify() => notifyListeners();

  void finishOnboarding() {
    onboarded = true;
    _p.setBool('onboarded', true);
    notifyListeners();
  }

  void toggleFolder(String f) {
    excluded.contains(f) ? excluded.remove(f) : excluded.add(f);
    _p.setStringList('excluded', excluded.toList());
    notifyListeners();
  }

  List<Collection> group(Kind kind) {
    final m = <String, List<Song>>{};
    for (final s in songs) {
      final key = switch (kind) {
        Kind.album => s.album,
        Kind.artist => s.artist,
        Kind.folder => s.folder,
        Kind.genre => s.genre,
        Kind.playlist => '',
      };
      if (key.isNotEmpty) (m[key] ??= []).add(s);
    }
    final out = m.entries.map((e) {
      final list = e.value;
      if (kind == Kind.album) list.sort((a, b) => a.track.compareTo(b.track));
      final sub = kind == Kind.album ? list.first.artist : songCount(list.length);
      return Collection(kind, e.key, sub, list);
    }).toList()..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return out;
  }

  List<Collection> get playlistCollections {
    final byId = {for (final s in songs) s.id: s};
    List<Song> pick(Iterable<int> ids) => ids.map((i) => byId[i]).whereType<Song>().toList();
    return [
      if (liked.isNotEmpty) Collection(Kind.playlist, 'Favourites', songCount(pick(liked).length), pick(liked)),
      for (final e in playlists.entries) Collection(Kind.playlist, e.key, songCount(pick(e.value).length), pick(e.value)),
    ];
  }

  List<Collection> get recentAlbums {
    final albums = group(Kind.album);
    int newest(Collection c) => c.songs.map((s) => s.added).reduce(max);
    albums.sort((a, b) => newest(b).compareTo(newest(a)));
    return albums.take(3).toList();
  }

  // ---------- settings ----------

  void setSkipShort(bool v) => _set(() => skipShort = v, () => _p.setBool('skipShort', v));
  void setGapless(bool v) => _set(() => gapless = v, () => _p.setBool('gapless', v));
  void setCrossfade(int v) => _set(() => crossfade = v, () => _p.setInt('crossfade', v));
  void setAccent(Color c) => _set(() => accent = c, () {
    _p.setInt('accent', c.toARGB32());
    _pushWidget();
  });
  void setEq(bool v) => _set(() => eq.setEnabled(v), () => _p.setBool('eq', v));

  void _set(void Function() change, void Function() persist) {
    change();
    persist();
    notifyListeners();
  }

  void addRecent(String q) {
    q = q.trim();
    if (q.isEmpty) return;
    recents = [q, ...recents.where((r) => r.toLowerCase() != q.toLowerCase())].take(8).toList();
    _p.setStringList('recents', recents);
    notifyListeners();
  }

  void clearRecents() => _set(() => recents = [], () => _p.setStringList('recents', []));

  bool isLiked(Song s) => liked.contains(s.id);

  void toggleLike(Song s) {
    liked.contains(s.id) ? liked.remove(s.id) : liked.add(s.id);
    _p.setStringList('liked', liked.map((i) => '$i').toList());
    notifyListeners();
  }

  void savePlaylist(String name, List<Song> list) {
    playlists[name] = list.map((s) => s.id).toList();
    _savePlaylists();
  }

  void deletePlaylist(String name) {
    if (name == 'Favourites' && !playlists.containsKey(name)) {
      liked.clear();
      _p.setStringList('liked', []);
    }
    playlists.remove(name);
    _savePlaylists();
  }

  void _savePlaylists() {
    _p.setString('playlists', jsonEncode(playlists));
    notifyListeners();
  }

  // ---------- playback ----------

  Song? get current {
    final i = player.currentIndex;
    return i != null && i < queue.length ? queue[i] : null;
  }

  int get index => player.currentIndex ?? 0;

  List<Song> get upcoming => queue.isEmpty ? [] : queue.sublist(min(index + 1, queue.length));

  AudioSource _source(Song s) => AudioSource.uri(
    Uri.parse(s.uri),
    tag: MediaItem(
      id: '${s.id}',
      title: s.title,
      artist: s.artist,
      album: s.album,
      duration: Duration(milliseconds: s.duration),
    ),
  );

  Future<void> playList(List<Song> list, {int start = 0, bool shuffle = false}) async {
    if (list.isEmpty) return;
    var l = List.of(list);
    if (shuffle) {
      l.shuffle();
      start = 0;
    }
    shuffleOn = shuffle;
    queue = l;
    notifyListeners();
    await player.setAudioSources(l.map(_source).toList(), initialIndex: start);
    player.play();
  }

  Future<void> addToQueue(Song s) async {
    if (queue.isEmpty) return playList([s]);
    queue.add(s);
    notifyListeners();
    await player.addAudioSource(_source(s));
  }

  Future<void> removeAt(int i) async {
    queue.removeAt(i);
    notifyListeners();
    await player.removeAudioSourceAt(i);
  }

  Future<void> move(int from, int to) async {
    queue.insert(to, queue.removeAt(from));
    notifyListeners();
    await player.moveAudioSource(from, to);
  }

  Future<void> clearUpcoming() async {
    final start = index + 1;
    if (start >= queue.length) return;
    queue.removeRange(start, queue.length);
    notifyListeners();
    await player.removeAudioSourceRange(start, player.sequence.length);
  }

  /// Shuffles what comes after the current song in place, without interrupting playback.
  Future<void> toggleShuffle() async {
    shuffleOn = !shuffleOn;
    notifyListeners();
    if (!shuffleOn) return;
    final base = index + 1;
    final target = upcoming..shuffle();
    for (var k = 0; k < target.length; k++) {
      final j = queue.indexOf(target[k], base + k);
      if (j != base + k) await move(j, base + k);
    }
  }

  void cycleRepeat() => player.setLoopMode(switch (player.loopMode) {
    LoopMode.off => LoopMode.all,
    LoopMode.all => LoopMode.one,
    LoopMode.one => LoopMode.off,
  });

  void previous() =>
      player.position > const Duration(seconds: 3) || !player.hasPrevious ? player.seek(Duration.zero) : player.seekToPrevious();

  void togglePlay() => player.playing ? player.pause() : player.play();
}
