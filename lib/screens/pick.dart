import 'package:material_ui/material_ui.dart';

import '../media.dart';
import '../state.dart';
import '../ui.dart';

/// Creates playlist [name], or edits it when it exists: pick its songs, then save.
Future<void> editPlaylist(BuildContext context, String name) async {
  final ids = await Navigator.push<List<int>>(
    context,
    MaterialPageRoute(builder: (_) => PickSongsScreen(name, initial: app.playlists[name] ?? const [])),
  );
  if (ids != null) app.savePlaylist(name, ids);
}

/// Prompts for a new playlist name, then opens the picker.
Future<void> newPlaylist(BuildContext context) async {
  final name = await askPlaylistName(context, 'New playlist');
  if (name != null && context.mounted) await editPlaylist(context, name);
}

/// Checklist of every song; pops with the picked ids (kept songs first in their order, new ones appended).
class PickSongsScreen extends StatefulWidget {
  final String name;
  final List<int> initial;
  const PickSongsScreen(this.name, {super.key, required this.initial});
  @override
  State<PickSongsScreen> createState() => _PickSongsScreenState();
}

class _PickSongsScreenState extends State<PickSongsScreen> {
  late final picked = List.of(widget.initial);
  String q = '';

  @override
  Widget build(BuildContext context) {
    final all = List.of(app.songs)..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    final ql = q.toLowerCase();
    final shown = q.isEmpty ? all : all.where((s) => '${s.title} ${s.artist} ${s.album}'.toLowerCase().contains(ql)).toList();
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.fromLTRB(20, topPad(context), 20, 16 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Row(
              spacing: 12,
              children: [
                RoundButton(label: 'Cancel', onTap: () => Navigator.pop(context), child: const Icon(Icons.close, size: 22)),
                Expanded(
                  child: Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: grotesk(22, ls: 0)),
                ),
              ],
            ),
            TextField(
              onChanged: (v) => setState(() => q = v),
              decoration: const InputDecoration(hintText: 'Filter songs', prefixIcon: Icon(Icons.search)),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: shown.length,
                itemBuilder: (_, i) {
                  final s = shown[i];
                  final on = picked.contains(s.id);
                  void toggle() => setState(() => on ? picked.remove(s.id) : picked.add(s.id));
                  return SongRow(
                    s,
                    onTap: toggle,
                    trailing: Checkbox(value: on, activeColor: app.accent, checkColor: bg, onChanged: (_) => toggle()),
                  );
                },
              ),
            ),
            Pill('Save · ${songCount(picked.length)}', color: app.accent, onTap: () => Navigator.pop(context, picked)),
          ],
        ),
      ),
    );
  }
}
