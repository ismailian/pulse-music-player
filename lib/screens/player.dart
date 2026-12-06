import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../media.dart';
import '../state.dart';
import '../ui.dart';

void openNowPlaying(BuildContext context) =>
    Navigator.push(context, MaterialPageRoute(fullscreenDialog: true, builder: (_) => const NowPlayingScreen()));

Widget _playIcon(double size, Color color) =>
    Icon(app.player.playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: size, color: color);

/// Screen 4.
class NowPlayingScreen extends StatelessWidget {
  const NowPlayingScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final s = app.current;
        final accent = app.accent;
        if (s == null) {
          return Center(
            child: Text('Nothing playing', style: inter(15, color: muted)),
          );
        }
        final loop = app.player.loopMode;
        return FitColumn(
          padding: EdgeInsets.fromLTRB(20, topPad(context), 20, 24 + MediaQuery.paddingOf(context).bottom),
          gap: 20,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                RoundButton(
                  label: 'Minimize player',
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.keyboard_arrow_down, size: 26),
                ),
                Text('NOW PLAYING', style: grotesk(15, ls: 0.12)),
                RoundButton(
                  label: 'Lyrics',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LyricsScreen())),
                  child: const Icon(Icons.mic_none, size: 22),
                ),
              ],
            ),
            Container(
              height: 250,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(28)),
              child: Stack(
                children: [
                  const Positioned(right: -40, top: -30, child: Rings()),
                  Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'TRACK ${_two(app.index + 1)} / ${_two(app.queue.length)}',
                          style: inter(12, w: FontWeight.w600, color: bg, ls: 0.1),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 12,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: grotesk(34, color: bg, height: 1.05).copyWith(background: Paint()..color = accent),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${iso(s.artist)} · ${iso(s.album)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: inter(15, w: FontWeight.w500, color: bg),
                                  ),
                                ],
                              ),
                            ),
                            RoundButton(
                              label: app.isLiked(s) ? 'Remove from favourites' : 'Add to favourites',
                              color: bg,
                              fg: accent,
                              onTap: () => app.toggleLike(s),
                              child: Icon(app.isLiked(s) ? Icons.favorite : Icons.favorite_border, size: 20),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            withPosition(
              (pos, total) => Column(
                children: [
                  WaveSeek(pos: pos, total: total, onSeek: app.player.seek),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(fmt(pos), style: inter(12, color: muted)),
                      Text(fmt(total), style: inter(12, color: muted)),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  RoundButton(
                    label: app.shuffleOn ? 'Shuffle on' : 'Shuffle off',
                    color: Colors.transparent,
                    fg: app.shuffleOn ? accent : muted,
                    onTap: app.toggleShuffle,
                    child: const Icon(Icons.shuffle, size: 22),
                  ),
                  RoundButton(label: 'Previous', size: 56, onTap: app.previous, child: const Icon(Icons.skip_previous_rounded, size: 30)),
                  RoundButton(
                    label: app.player.playing ? 'Pause' : 'Play',
                    size: 96,
                    height: 68,
                    color: Colors.white,
                    onTap: app.togglePlay,
                    child: _playIcon(34, bg),
                  ),
                  RoundButton(
                    label: 'Next',
                    size: 56,
                    onTap: app.player.hasNext ? app.player.seekToNext : null,
                    child: const Icon(Icons.skip_next_rounded, size: 30),
                  ),
                  RoundButton(
                    label: 'Repeat: ${loop.name}',
                    color: Colors.transparent,
                    fg: loop == LoopMode.off ? muted : accent,
                    onTap: app.cycleRepeat,
                    child: Icon(loop == LoopMode.one ? Icons.repeat_one : Icons.repeat, size: 22),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(22)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionHeader(
                    Text('Up next', style: grotesk(15, ls: 0)),
                    action: 'Open queue',
                    onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QueueScreen())),
                  ),
                  if (app.upcoming.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text('Nothing queued after this song.', style: inter(14, color: muted)),
                    ),
                  for (final n in app.upcoming.take(2))
                    SongRow(n, height: 52, onTap: () => app.player.seek(Duration.zero, index: app.queue.indexOf(n, app.index + 1))),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

String _two(int n) => n.toString().padLeft(2, '0');

/// Screen 5.
class QueueScreen extends StatelessWidget {
  const QueueScreen({super.key});

  Future<void> _save(BuildContext context) async {
    final ctl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: surface,
        title: Text('Save as playlist', style: grotesk(20, ls: 0)),
        content: TextField(
          controller: ctl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Playlist name'),
          onSubmitted: (v) => Navigator.pop(c, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, ctl.text), child: const Text('Save')),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty) return;
    app.savePlaylist(name.trim(), app.queue);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved “${name.trim()}”')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final accent = app.accent;
        final s = app.current;
        final next = app.upcoming;
        final base = app.index + 1;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, topPad(context), 20, 24 + MediaQuery.paddingOf(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 20,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  RoundButton(
                    label: 'Back to player',
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.keyboard_arrow_down, size: 26),
                  ),
                  Text('Queue', style: grotesk(22, ls: 0)),
                  TextButton(
                    onPressed: next.isEmpty ? null : app.clearUpcoming,
                    style: TextButton.styleFrom(foregroundColor: accent, minimumSize: const Size(44, 44)),
                    child: Text('Clear', style: inter(14, w: FontWeight.w600)),
                  ),
                ],
              ),
              if (s != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    const SectionLabel('NOW PLAYING'),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(20)),
                      child: Row(
                        spacing: 12,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            padding: const EdgeInsets.only(bottom: 12),
                            alignment: Alignment.bottomCenter,
                            decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(12)),
                            child: const Bars(color: bg, heights: [12, 22, 8]),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: inter(15, w: FontWeight.w600, color: accent),
                                ),
                                withPosition(
                                  (pos, total) => Text(
                                    '${iso(s.artist)} · ${fmt(pos)} / ${fmt(total)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: inter(13, color: muted),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: SectionLabel('NEXT UP · ${next.length} SONGS')),
                        Text('Drag to reorder', style: inter(12, color: muted)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (next.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: Text(
                          'Your queue is empty.\nAdd songs from any list with a long press.',
                          textAlign: TextAlign.center,
                          style: inter(15, color: muted, height: 1.5),
                        ),
                      )
                    else
                      Expanded(
                        child: ReorderableListView.builder(
                          padding: EdgeInsets.zero,
                          buildDefaultDragHandles: false,
                          itemCount: next.length,
                          onReorderItem: (from, to) => app.move(base + from, base + to),
                          itemBuilder: (context, i) {
                            final q = next[i];
                            return Container(
                              key: ObjectKey('$i-${q.id}'),
                              height: 58,
                              color: bg,
                              child: DecoratedBox(
                                decoration: const BoxDecoration(
                                  border: Border(bottom: BorderSide(color: surface2)),
                                ),
                                child: SongRow(
                                  q,
                                  height: 58,
                                  onTap: () => app.player.seek(Duration.zero, index: base + i),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Remove ${q.title}',
                                        onPressed: () => app.removeAt(base + i),
                                        icon: const Icon(Icons.close, size: 18, color: muted),
                                      ),
                                      ReorderableDragStartListener(
                                        index: i,
                                        child: const SizedBox(
                                          width: 24,
                                          height: 44,
                                          child: Icon(Icons.drag_indicator, size: 20, color: Color(0xFF6E6E6E)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
              Pill(
                'Save as playlist',
                icon: Icons.add,
                color: Colors.transparent,
                fg: Colors.white,
                border: const BorderSide(color: dim, width: 1.5),
                onTap: app.queue.isEmpty ? null : () => _save(context),
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// Screen 6.
class LyricsScreen extends StatefulWidget {
  const LyricsScreen({super.key});
  @override
  State<LyricsScreen> createState() => _LyricsScreenState();
}

class _LyricsScreenState extends State<LyricsScreen> {
  static const scales = [1.0, 1.2, 0.85];
  int scale = 0;
  int? songId;
  Future<List<LyricLine>> lyrics = Future.value(const []);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      final s = app.current;
      final accent = app.accent;
      if (s != null && s.id != songId) {
        songId = s.id;
        lyrics = loadLyrics(s);
      }
      final k = scales[scale];
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: accent,
          body: Padding(
            padding: EdgeInsets.fromLTRB(20, topPad(context), 20, 28 + MediaQuery.paddingOf(context).bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 24,
              children: [
                Row(
                  children: [
                    RoundButton(
                      label: 'Back to player',
                      color: bg,
                      onTap: () => Navigator.pop(context),
                      child: const Icon(Icons.keyboard_arrow_down, size: 26),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            s?.title ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: inter(15, w: FontWeight.w700, color: bg),
                          ),
                          Text(
                            s?.artist ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: inter(13, w: FontWeight.w500, color: bg),
                          ),
                        ],
                      ),
                    ),
                    RoundButton(
                      label: 'Text size',
                      color: bg,
                      onTap: () => setState(() => scale = (scale + 1) % scales.length),
                      child: Text(
                        'Aa',
                        style: inter(15, w: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: FutureBuilder<List<LyricLine>>(
                    future: lyrics,
                    builder: (context, snap) {
                      final lines = snap.data ?? const <LyricLine>[];
                      final style = grotesk(26 * k, color: bg, ls: -0.01, height: 1.2);
                      if (snap.connectionState != ConnectionState.done) return const SizedBox();
                      if (lines.isEmpty) {
                        return Text(
                          'No lyrics for this song.\n\nPut a .lrc file with the same name next to it, or embed lyrics in its tags.',
                          style: inter(16 * k, w: FontWeight.w500, color: bg, height: 1.4),
                        );
                      }
                      if (lines.first.time == null) {
                        return ListView(
                          padding: EdgeInsets.zero,
                          children: [
                            for (final l in lines)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 18),
                                child: Text(l.text, style: style),
                              ),
                          ],
                        );
                      }
                      return withPosition((pos, _) {
                        final cur = currentLine(lines, pos);
                        final from = (cur - 2).clamp(0, lines.length);
                        return ClipRect(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 18,
                            children: [
                              for (var i = from; i < lines.length && i < from + 8; i++)
                                AnimatedDefaultTextStyle(
                                  duration: const Duration(milliseconds: 200),
                                  style: i == cur
                                      ? style.copyWith(fontSize: 30 * k)
                                      : style.copyWith(color: bg.withValues(alpha: i < cur ? 0.4 : 0.6)),
                                  child: Text(lines[i].text.isEmpty ? '♪' : lines[i].text),
                                ),
                            ],
                          ),
                        );
                      });
                    },
                  ),
                ),
                withPosition(
                  (pos, total) => Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: total.inMilliseconds == 0 ? 0 : pos.inMilliseconds / total.inMilliseconds,
                          minHeight: 4,
                          color: bg,
                          backgroundColor: bg.withValues(alpha: 0.2),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            fmt(pos),
                            style: inter(12, w: FontWeight.w600, color: bg),
                          ),
                          Text(
                            fmt(total),
                            style: inter(12, w: FontWeight.w600, color: bg),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 28,
                  children: [
                    RoundButton(
                      label: 'Previous',
                      size: 52,
                      color: Colors.transparent,
                      fg: bg,
                      onTap: app.previous,
                      child: const Icon(Icons.skip_previous_rounded, size: 32),
                    ),
                    RoundButton(
                      label: app.player.playing ? 'Pause' : 'Play',
                      size: 72,
                      color: bg,
                      onTap: app.togglePlay,
                      child: _playIcon(34, accent),
                    ),
                    RoundButton(
                      label: 'Next',
                      size: 52,
                      color: Colors.transparent,
                      fg: bg,
                      onTap: app.player.hasNext ? app.player.seekToNext : null,
                      child: const Icon(Icons.skip_next_rounded, size: 32),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
