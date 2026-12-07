import 'package:material_ui/material_ui.dart';

import '../media.dart';
import '../state.dart';
import '../ui.dart';
import 'pick.dart';
import 'player.dart';

const libraryTabs = ['Songs', 'Albums', 'Artists', 'Playlists', 'Folders'];

void openCollection(BuildContext context, Collection c) => Navigator.push(context, MaterialPageRoute(builder: (_) => CollectionScreen(c)));

/// Screen 2.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  bool az = true;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final accent = app.accent;
    final songs = app.songs;
    final tab = app.libraryTab;
    // Header, tabs and section titles stay put; only the list under them scrolls.
    return Padding(
      padding: EdgeInsets.fromLTRB(20, topPad(context), 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Library', style: grotesk(34))),
              RoundButton(
                label: 'Shuffle all',
                size: 48,
                color: accent,
                fg: bg,
                onTap: songs.isEmpty
                    ? null
                    : () {
                        app.playList(songs, shuffle: true);
                        openNowPlaying(context);
                      },
                child: const Icon(Icons.shuffle, size: 22),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              spacing: 8,
              children: [
                for (var i = 0; i < libraryTabs.length; i++)
                  Material(
                    color: i == tab ? Colors.white : surface2,
                    shape: const StadiumBorder(),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => setState(() => app.libraryTab = i),
                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.center,
                        child: Text(
                          libraryTabs[i],
                          style: inter(14, w: FontWeight.w600, color: i == tab ? bg : Colors.white),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (app.loaded && songs.isEmpty)
            ..._empty(context)
          else if (tab == 0)
            ..._songsTab(context, songs)
          else
            ..._groupTab(context, tab),
        ],
      ),
    );
  }

  List<Widget> _empty(BuildContext context) => [
    const SizedBox(height: 40),
    Text('No music yet', textAlign: TextAlign.center, style: grotesk(22, ls: 0)),
    const SizedBox(height: 8),
    Text(
      'Copy audio files to this phone, then rescan.',
      textAlign: TextAlign.center,
      style: inter(15, color: muted),
    ),
    const SizedBox(height: 20),
    Pill('Rescan library', color: app.accent, onTap: app.scan),
  ];

  List<Widget> _songsTab(BuildContext context, List<Song> songs) {
    final sorted = List.of(songs)
      ..sort(az ? (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()) : (a, b) => b.added.compareTo(a.added));
    final recent = app.recentAlbums;
    return [
      SectionHeader(const Text('Recently added'), action: 'See all', onAction: () => setState(() => app.libraryTab = 1)),
      const SizedBox(height: 4),
      Row(
        spacing: 12,
        children: [
          for (final c in recent)
            SizedBox(
              width: 108,
              child: InkWell(
                onTap: () => openCollection(context, c),
                borderRadius: BorderRadius.circular(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ArtTile(c.title, uri: c.songs.first.uri, color: c.songs.any((s) => s.id == app.current?.id) ? app.accent : null),
                    const SizedBox(height: 8),
                    Text(
                      c.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: inter(13, w: FontWeight.w600),
                    ),
                    Text(
                      c.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: inter(12, color: muted),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 18),
      SectionHeader(
        Text.rich(
          TextSpan(
            text: 'Songs ',
            children: [
              TextSpan(
                text: '${sorted.length}',
                style: grotesk(17, w: FontWeight.w500, color: muted, ls: 0),
              ),
            ],
          ),
        ),
        action: az ? 'A–Z' : 'Recent',
        onAction: () => setState(() => az = !az),
      ),
      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.only(bottom: 12),
          itemCount: sorted.length,
          itemBuilder: (_, i) => SongRow(sorted[i], onTap: () => app.playList(sorted, start: i)),
        ),
      ),
    ];
  }

  List<Widget> _groupTab(BuildContext context, int tab) {
    final list = switch (tab) {
      1 => app.group(Kind.album),
      2 => app.group(Kind.artist),
      3 => app.playlistCollections,
      _ => app.group(Kind.folder),
    };
    final add = Pill('New playlist', icon: Icons.add, color: surface2, fg: Colors.white, height: 48, onTap: () => newPlaylist(context));
    if (list.isEmpty && tab == 3) {
      return [
        add,
        const SizedBox(height: 32),
        Text(
          'No playlists yet.\nCreate one, like songs, or save your queue.',
          textAlign: TextAlign.center,
          style: inter(15, color: muted, height: 1.5),
        ),
      ];
    }
    return [
      if (tab == 3) ...[add, const SizedBox(height: 8)],
      Expanded(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 12),
          children: [for (final c in list) CollectionRow(c, onTap: () => openCollection(context, c))],
        ),
      ),
    ];
  }
}

/// Screen 3: album, and the same layout for artists, playlists, folders and genres.
class CollectionScreen extends StatelessWidget {
  final Collection c;
  const CollectionScreen(this.c, {super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        // Playlists are re-read so edits show up while this screen is open.
        final mine = c.kind == Kind.playlist && app.playlists.containsKey(c.title);
        final songs = mine ? app.playlistCollections.firstWhere((p) => p.title == c.title, orElse: () => c).songs : c.songs;
        final mins = (songs.fold<int>(0, (a, s) => a + s.duration) / 60000).round();
        final genre = songs.map((s) => s.genre).firstWhere((g) => g.isNotEmpty, orElse: () => '');
        final year = songs.map((s) => s.year).firstWhere((y) => y > 0, orElse: () => 0);
        final playingHere = songs.any((s) => s.id == app.current?.id);
        final cardColor = playingHere ? app.accent : colorFor(c.title);
        final label = switch (c.kind) {
          Kind.album => year > 0 ? 'ALBUM · $year' : 'ALBUM',
          Kind.artist => 'ARTIST',
          Kind.playlist => 'PLAYLIST',
          Kind.folder => 'FOLDER',
          Kind.genre => 'GENRE',
        };
        return ListView(
          padding: EdgeInsets.fromLTRB(20, topPad(context), 20, 24 + MediaQuery.paddingOf(context).bottom),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                RoundButton(label: 'Back to library', onTap: () => Navigator.pop(context), child: const Icon(Icons.chevron_left, size: 24)),
                PopupMenuButton<String>(
                  tooltip: 'More options',
                  color: surface2,
                  onSelected: (v) {
                    if (v == 'queue') {
                      for (final s in songs) {
                        app.addToQueue(s);
                      }
                    } else if (v == 'edit') {
                      editPlaylist(context, c.title);
                    } else {
                      app.deletePlaylist(c.title);
                      Navigator.pop(context);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'queue', child: Text('Add all to queue')),
                    if (mine) const PopupMenuItem(value: 'edit', child: Text('Edit songs')),
                    if (c.kind == Kind.playlist) const PopupMenuItem(value: 'delete', child: Text('Delete playlist')),
                  ],
                  child: const RoundButton(label: 'More options', onTap: null, child: Icon(Icons.more_horiz, size: 22)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              height: 200,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(28)),
              child: Stack(
                children: [
                  const Positioned(right: -40, top: -40, child: Rings()),
                  Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          label,
                          style: inter(12, w: FontWeight.w600, color: bg, ls: 0.1),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: grotesk(34, color: bg, height: 1.05).copyWith(background: Paint()..color = cardColor),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              c.subtitle,
                              style: inter(15, w: FontWeight.w500, color: bg),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text([songCount(songs.length), '$mins min', if (genre.isNotEmpty) genre].join(' · '), style: inter(13, color: muted)),
            const SizedBox(height: 16),
            Row(
              spacing: 10,
              children: [
                Expanded(
                  child: Pill(
                    'Play',
                    icon: Icons.play_arrow,
                    onTap: songs.isEmpty
                        ? null
                        : () {
                            app.playList(songs);
                            openNowPlaying(context);
                          },
                  ),
                ),
                Expanded(
                  child: Pill(
                    'Shuffle',
                    icon: Icons.shuffle,
                    color: surface2,
                    fg: Colors.white,
                    onTap: songs.isEmpty
                        ? null
                        : () {
                            app.playList(songs, shuffle: true);
                            openNowPlaying(context);
                          },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < songs.length; i++) _TrackRow(i, songs[i], () => app.playList(songs, start: i)),
          ],
        );
      },
    ),
  );
}

class _TrackRow extends StatelessWidget {
  final int i;
  final Song s;
  final VoidCallback onTap;
  const _TrackRow(this.i, this.s, this.onTap);

  @override
  Widget build(BuildContext context) {
    final on = app.current?.id == s.id;
    return InkWell(
      onTap: onTap,
      onLongPress: () => queueSong(context, s),
      child: Container(
        height: 52,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: surface2)),
        ),
        child: Row(
          spacing: 14,
          children: [
            SizedBox(
              width: 22,
              child: Text(
                (i + 1).toString().padLeft(2, '0'),
                style: inter(14, w: FontWeight.w600, color: on ? app.accent : muted),
              ),
            ),
            Expanded(
              child: Text(
                s.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: inter(15, w: FontWeight.w500, color: on ? app.accent : Colors.white),
              ),
            ),
            Text(
              fmt(Duration(milliseconds: s.duration)),
              style: inter(13, color: muted),
            ),
          ],
        ),
      ),
    );
  }
}
