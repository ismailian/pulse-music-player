import 'package:material_ui/material_ui.dart';

import '../state.dart';
import '../ui.dart';
import 'library.dart';

/// Screen 7.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final ctl = TextEditingController();

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  void _setQuery(String q) {
    ctl.text = q;
    ctl.selection = TextSelection.collapsed(offset: q.length);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final q = ctl.text.trim().toLowerCase();
    return ListView(
      padding: EdgeInsets.fromLTRB(20, topPad(context), 20, 12),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        Text('Search', style: grotesk(34)),
        const SizedBox(height: 18),
        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: surface2, borderRadius: BorderRadius.circular(26)),
          child: Row(
            spacing: 10,
            children: [
              const Icon(Icons.search, color: muted, size: 22),
              Expanded(
                child: TextField(
                  controller: ctl,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: app.addRecent,
                  textInputAction: TextInputAction.search,
                  cursorColor: app.accent,
                  style: inter(15, color: Colors.white),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: 'Songs, artists, albums, folders',
                    hintStyle: inter(15, color: const Color(0xFF8A8A8A)),
                  ),
                ),
              ),
              if (q.isNotEmpty)
                IconButton(
                  tooltip: 'Clear search',
                  onPressed: () => _setQuery(''),
                  icon: const Icon(Icons.close, color: muted, size: 20),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ...(q.isEmpty ? _browse(context) : _results(context, q)),
      ],
    );
  }

  List<Widget> _browse(BuildContext context) {
    var genres = app.group(Kind.genre);
    // Untagged libraries have no genres: browse the biggest folders instead.
    final byGenre = genres.isNotEmpty;
    if (!byGenre) genres = app.group(Kind.folder);
    genres.sort((a, b) => b.songs.length.compareTo(a.songs.length));
    final colors = [app.accent, const Color(0xFFFF4FA3), const Color(0xFF3DDCFF), const Color(0xFFFFB224), const Color(0xFFA99BFF)];
    final tiles = <Widget>[
      for (var i = 0; i < genres.length && i < 5; i++) _GenreTile(genres[i].title, colors[i], bg, () => openCollection(context, genres[i])),
      _GenreTile(byGenre ? 'Folders' : 'All folders', const Color(0xFF262626), Colors.white, () {
        app.libraryTab = 4;
        app.shellTab = 0;
        app.notify();
      }),
    ];
    return [
      if (app.recents.isNotEmpty) ...[
        SectionHeader(const Text('Recent'), action: 'Clear', onAction: app.clearRecents),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final r in app.recents)
              Material(
                color: surface2,
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => _setQuery(r),
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    child: Text(r, style: inter(14, w: FontWeight.w500)),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
      ],
      Text(byGenre ? 'Browse by genre' : 'Browse folders', style: grotesk(17, ls: 0)),
      const SizedBox(height: 10),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 165 / 82,
        children: tiles,
      ),
    ];
  }

  List<Widget> _results(BuildContext context, String q) {
    bool has(String s) => s.toLowerCase().contains(q);
    final songs = app.songs.where((s) => has(s.title) || has(s.artist) || has(s.album)).take(30).toList();
    final groups = [
      for (final k in [Kind.album, Kind.artist, Kind.folder]) ...app.group(k).where((c) => has(c.title)).take(5),
    ];
    if (songs.isEmpty && groups.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 32),
          child: Text(
            'No matches for “${ctl.text.trim()}”.',
            textAlign: TextAlign.center,
            style: inter(15, color: muted),
          ),
        ),
      ];
    }
    return [
      for (final c in groups)
        CollectionRow(
          c,
          onTap: () {
            app.addRecent(ctl.text);
            openCollection(context, c);
          },
        ),
      if (songs.isNotEmpty) ...[
        const SizedBox(height: 12),
        SectionLabel('SONGS · ${songs.length}'),
        for (var i = 0; i < songs.length; i++)
          SongRow(
            songs[i],
            onTap: () {
              app.addRecent(ctl.text);
              app.playList(songs, start: i);
            },
          ),
      ],
    ];
  }
}

class _GenreTile extends StatelessWidget {
  final String name;
  final Color color, fg;
  final VoidCallback onTap;
  const _GenreTile(this.name, this.color, this.fg, this.onTap);

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: grotesk(17, color: fg, ls: 0),
        ),
      ),
    ),
  );
}
