import 'dart:math';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'media.dart';
import 'state.dart';

const bg = Color(0xFF101010);
const surface = Color(0xFF1A1A1A);
const surface2 = Color(0xFF1E1E1E);
const line = Color(0xFF222222);
const muted = Color(0xFFA3A3A3);
const dim = Color(0xFF3A3A3A);
const palette = [Color(0xFFFF4FA3), Color(0xFF3DDCFF), Color(0xFFFFB224), Color(0xFF8F7CFF), Color(0xFF5EE3B5), Color(0xFFE7E3DA)];

/// Stable FNV-1a hash (String.hashCode isn't stable across runs).
int stableHash(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
  }
  return h;
}

Color colorFor(String key) => palette[stableHash(key) % palette.length];

TextStyle grotesk(double size, {FontWeight w = FontWeight.w700, Color? color, double ls = -0.02, double? height}) =>
    TextStyle(fontFamily: 'SpaceGrotesk', fontSize: size, fontWeight: w, color: color, letterSpacing: size * ls, height: height);

TextStyle inter(double size, {FontWeight w = FontWeight.w400, Color? color, double ls = 0, double? height}) =>
    TextStyle(fontFamily: 'Inter', fontSize: size, fontWeight: w, color: color, letterSpacing: size * ls, height: height);

/// Top padding of the design (56px on a status-bar-less mock) = status bar + 12.
double topPad(BuildContext c) => MediaQuery.paddingOf(c).top + 12;

/// Scrolls only when the screen is shorter than the design; otherwise fills it so Spacers work.
class FitColumn extends StatelessWidget {
  final EdgeInsets padding;
  final double gap;
  final List<Widget> children;
  const FitColumn({super.key, required this.padding, required this.gap, required this.children});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: IntrinsicHeight(
          child: Padding(
            padding: padding,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: gap, children: children),
          ),
        ),
      ),
    ),
  );
}

class RoundButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String label;
  final double w, h;
  final Color color, fg;
  const RoundButton({
    super.key,
    required this.child,
    required this.onTap,
    required this.label,
    double size = 44,
    double? height,
    this.color = surface2,
    this.fg = Colors.white,
  }) : w = size,
       h = height ?? size;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: color,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          width: w,
          height: h,
          child: IconTheme(
            data: IconThemeData(color: fg),
            child: Center(child: child),
          ),
        ),
      ),
    ),
  );
}

/// Pill button (Play / Shuffle / Start listening / Save as playlist).
class Pill extends StatelessWidget {
  final String text;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color color, fg;
  final double height;
  final BorderSide border;
  const Pill(
    this.text, {
    super.key,
    this.icon,
    this.onTap,
    this.color = Colors.white,
    this.fg = bg,
    this.height = 54,
    this.border = BorderSide.none,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    shape: StadiumBorder(side: border),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: SizedBox(
        height: height,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            if (icon != null) Icon(icon, size: 20, color: fg),
            Text(
              text,
              style: inter(height > 55 ? 16 : 15, w: FontWeight.w600, color: fg),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Song's embedded cover, or [fallback] while loading / when it has none.
class Cover extends StatelessWidget {
  final String? uri;
  final double size;
  final Widget fallback;
  const Cover(this.uri, {super.key, required this.size, required this.fallback});

  @override
  Widget build(BuildContext context) => uri == null
      ? fallback
      : FutureBuilder<Uint8List?>(
          future: loadArt(uri!),
          builder: (_, snap) =>
              snap.data == null ? fallback : Image.memory(snap.data!, width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true),
        );
}

/// Cover of [uri] if it has one, else a generated tile with the design's geometric marks (rings, slab, peak).
class ArtTile extends StatelessWidget {
  final String seed;
  final String? uri;
  final double size, radius;
  final Color? color;
  const ArtTile(this.seed, {super.key, this.uri, this.size = 108, this.radius = 18, this.color});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: Cover(
      uri,
      size: size,
      fallback: CustomPaint(size: Size.square(size), painter: _Marks(color ?? colorFor(seed), stableHash(seed) ~/ palette.length % 3)),
    ),
  );
}

class _Marks extends CustomPainter {
  final Color color;
  final int shape;
  _Marks(this.color, this.shape);

  @override
  void paint(Canvas c, Size s) {
    final k = s.width / 108;
    c.drawRect(Offset.zero & s, Paint()..color = color);
    final p = Paint()..color = bg;
    switch (shape) {
      case 0:
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9 * k;
        c.drawCircle(Offset(78 * k, 30 * k), 44 * k, p);
        c.drawCircle(Offset(78 * k, 30 * k), 20 * k, p);
      case 1:
        c.drawRRect(RRect.fromLTRBR(20 * k, 20 * k, 64 * k, 88 * k, Radius.circular(6 * k)), p);
      default:
        c.drawPath(
          Path()
            ..moveTo(0, s.height)
            ..lineTo(54 * k, 40 * k)
            ..lineTo(s.width, s.height)
            ..close(),
          p,
        );
    }
  }

  @override
  bool shouldRepaint(_Marks o) => o.color != color || o.shape != shape;
}

/// The big rings that sit behind the album / now-playing card.
class Rings extends StatelessWidget {
  const Rings({super.key});
  @override
  Widget build(BuildContext context) => CustomPaint(size: const Size.square(220), painter: _RingsPainter());
}

class _RingsPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = bg
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18;
    c.drawCircle(const Offset(110, 110), 100, p);
    c.drawCircle(const Offset(110, 110), 52, p);
  }

  @override
  bool shouldRepaint(_) => false;
}

class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: inter(12, w: FontWeight.w600, color: muted, ls: 0.1),
  );
}

class SectionHeader extends StatelessWidget {
  final Widget title;
  final String? action;
  final VoidCallback? onAction;
  const SectionHeader(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(
        child: DefaultTextStyle(
          style: grotesk(17, ls: 0, color: Colors.white),
          child: title,
        ),
      ),
      if (action != null)
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            foregroundColor: muted,
            minimumSize: const Size(44, 36),
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
          child: Text(action!, style: inter(13)),
        ),
    ],
  );
}

/// Song row: color tile, title/artist, duration. Long press adds to the queue.
class SongRow extends StatelessWidget {
  final Song song;
  final VoidCallback onTap;
  final double height;
  final Widget? trailing;
  const SongRow(this.song, {super.key, required this.onTap, this.height = 56, this.trailing});

  @override
  Widget build(BuildContext context) {
    final playing = app.current?.id == song.id;
    return InkWell(
      onTap: onTap,
      onLongPress: () => queueSong(context, song),
      child: SizedBox(
        height: height,
        child: Row(
          spacing: 12,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Cover(
                song.uri,
                size: 42,
                fallback: Container(width: 42, height: 42, color: playing ? app.accent : colorFor(song.album)),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: inter(15, w: FontWeight.w600, color: playing ? app.accent : Colors.white),
                  ),
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: inter(13, color: muted),
                  ),
                ],
              ),
            ),
            trailing ??
                Text(
                  fmt(Duration(milliseconds: song.duration)),
                  style: inter(13, color: muted),
                ),
          ],
        ),
      ),
    );
  }
}

Future<String?> askPlaylistName(BuildContext context, String title) async {
  final ctl = TextEditingController();
  final name = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: surface,
      title: Text(title, style: grotesk(20, ls: 0)),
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
  return name == null || name.trim().isEmpty ? null : name.trim();
}

void queueSong(BuildContext context, Song s) {
  app.addToQueue(s);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('Added “${s.title}” to the queue'), duration: const Duration(seconds: 2)));
}

/// Row for an album / artist / playlist / folder in lists.
class CollectionRow extends StatelessWidget {
  final Collection c;
  final VoidCallback onTap;
  const CollectionRow(this.c, {super.key, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: SizedBox(
      height: 64,
      child: Row(
        spacing: 12,
        children: [
          ArtTile(c.title, uri: c.songs.firstOrNull?.uri, size: 48, radius: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: inter(15, w: FontWeight.w600),
                ),
                Text(
                  c.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: inter(13, color: muted),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: muted, size: 20),
        ],
      ),
    ),
  );
}

/// Three equalizer bars (scan screen and queue "now playing" tile).
class Bars extends StatelessWidget {
  final Color color;
  final List<double> heights;
  const Bars({super.key, required this.color, this.heights = const [12, 20, 8]});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: 3,
    children: [
      for (final h in heights)
        Container(
          width: 4,
          height: h,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
    ],
  );
}

/// Design's switch: 52x32 track, 26px white knob.
class Toggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;
  const Toggle({super.key, required this.value, required this.onChanged, required this.label});

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    label: label,
    button: true,
    child: GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 52,
        height: 32,
        padding: const EdgeInsets.all(3),
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        decoration: BoxDecoration(color: value ? app.accent : dim, borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 26,
          height: 26,
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        ),
      ),
    ),
  );
}

/// Bars-as-seekbar from the Now Playing design; tap or drag to seek.
class WaveSeek extends StatelessWidget {
  final Duration pos, total;
  final ValueChanged<Duration> onSeek;
  const WaveSeek({super.key, required this.pos, required this.total, required this.onSeek});

  static final heights = [for (var i = 0; i < 44; i++) (10 + 40 * (sin(i * 0.55) * cos(i * 0.21)).abs()).roundToDouble()];

  @override
  Widget build(BuildContext context) {
    final frac = total.inMilliseconds == 0 ? 0.0 : (pos.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
    // No LayoutBuilder: this sits inside FitColumn's IntrinsicHeight.
    void seek(double x) => onSeek(total * (x / context.size!.width).clamp(0.0, 1.0));
    return Semantics(
      slider: true,
      label: 'Seek',
      value: '${fmt(pos)} of ${fmt(total)}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => seek(d.localPosition.dx),
        onHorizontalDragUpdate: (d) => seek(d.localPosition.dx),
        child: SizedBox(
          height: 56,
          child: Row(
            spacing: 3,
            children: [
              for (var i = 0; i < 44; i++)
                Expanded(
                  child: Container(
                    height: heights[i],
                    decoration: BoxDecoration(color: (i + 0.5) / 44 <= frac ? app.accent : dim, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Position stream as Durations, clamped to the track.
Widget withPosition(Widget Function(Duration pos, Duration total) build) => StreamBuilder<Duration>(
  stream: app.player.positionStream,
  builder: (context, snap) {
    final total = app.player.duration ?? Duration(milliseconds: app.current?.duration ?? 0);
    final pos = snap.data ?? Duration.zero;
    return build(pos > total ? total : pos, total);
  },
);
