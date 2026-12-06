import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../state.dart';
import '../ui.dart';
import 'scan.dart';

/// Screen 8.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final accent = app.accent;
    final folders = app.folderCounts.keys;
    final included = folders.where((f) => !app.excluded.contains(f)).length;
    void rescan() => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScanScreen()));
    return ListView(
      padding: EdgeInsets.fromLTRB(20, topPad(context), 20, 12),
      children: [
        Text('Settings', style: grotesk(34)),
        const SizedBox(height: 18),
        _Group('LIBRARY', [
          _Row('Music folders', value: '$included of ${folders.length}', chevron: true, onTap: rescan),
          _Row('Rescan library', value: _when(app.lastScan), onTap: rescan),
          _Row(
            'Skip files under 30 s',
            last: true,
            trailing: Toggle(label: 'Skip files under 30 seconds', value: app.skipShort, onChanged: app.setSkipShort),
          ),
        ]),
        const SizedBox(height: 18),
        _Group('PLAYBACK', [
          _Row(
            'Gapless playback',
            trailing: Toggle(label: 'Gapless playback', value: app.gapless, onChanged: app.setGapless),
          ),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF262626))),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Crossfade', style: inter(15, w: FontWeight.w500)),
                    ),
                    Text(
                      '${app.crossfade} s',
                      style: inter(15, w: FontWeight.w500, color: accent),
                    ),
                  ],
                ),
                SliderTheme(
                  data: SliderThemeData(
                    activeTrackColor: accent,
                    thumbColor: accent,
                    inactiveTrackColor: dim,
                    overlayShape: SliderComponentShape.noOverlay,
                    trackHeight: 4,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Slider(
                      value: app.crossfade.toDouble(),
                      min: 0,
                      max: 12,
                      divisions: 12,
                      label: '${app.crossfade} s',
                      semanticFormatterCallback: (v) => '${v.round()} seconds',
                      onChanged: (v) => app.setCrossfade(v.round()),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _Row('Equalizer', value: app.eq.enabled ? 'Custom' : 'Flat', chevron: true, last: true, onTap: () => _equalizer(context)),
        ]),
        const SizedBox(height: 18),
        Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 8), child: const SectionLabel('APPEARANCE')),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(20)),
          child: Row(
            children: [
              Expanded(
                child: Text('Accent color', style: inter(15, w: FontWeight.w500)),
              ),
              for (final e in accents.entries)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Semantics(
                    button: true,
                    selected: e.value == accent,
                    label: e.key,
                    child: GestureDetector(
                      onTap: () => app.setAccent(e.value),
                      child: Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(width: 2, color: e.value == accent ? Colors.white : Colors.transparent),
                        ),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(color: e.value, shape: BoxShape.circle),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Pulse 1.0.0',
          textAlign: TextAlign.center,
          style: inter(12, color: const Color(0xFF8A8A8A)),
        ),
      ],
    );
  }

  void _equalizer(BuildContext context) =>
      showModalBottomSheet(context: context, backgroundColor: surface, showDragHandle: true, builder: (_) => const _EqualizerSheet());
}

String _when(DateTime? t) {
  if (t == null) return 'Never';
  final now = DateTime.now();
  final hm = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  if (t.year == now.year && t.month == now.month && t.day == now.day) return 'Today, $hm';
  return '${t.day}/${t.month}, $hm';
}

class _Group extends StatelessWidget {
  final String label;
  final List<Widget> rows;
  const _Group(this.label, this.rows);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 8), child: SectionLabel(label)),
      Container(
        clipBehavior: Clip.antiAlias,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(20)),
        child: Column(children: rows),
      ),
    ],
  );
}

class _Row extends StatelessWidget {
  final String title;
  final String? value;
  final Widget? trailing;
  final bool chevron, last;
  final VoidCallback? onTap;
  const _Row(this.title, {this.value, this.trailing, this.chevron = false, this.last = false, this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      height: 54,
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: Color(0xFF262626))),
      ),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Text(title, style: inter(15, w: FontWeight.w500)),
          ),
          if (value != null) Text(value!, style: inter(13, color: muted)),
          if (trailing != null) trailing!,
          if (chevron) const Icon(Icons.chevron_right, size: 20, color: muted),
        ],
      ),
    ),
  );
}

class _EqualizerSheet extends StatelessWidget {
  const _EqualizerSheet();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) => Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            children: [
              Expanded(child: Text('Equalizer', style: grotesk(22, ls: 0))),
              Toggle(label: 'Equalizer on', value: app.eq.enabled, onChanged: app.setEq),
            ],
          ),
          FutureBuilder<AndroidEqualizerParameters>(
            future: app.current == null ? Future.error('idle') : app.eq.parameters.timeout(const Duration(seconds: 3)),
            builder: (context, snap) {
              final p = snap.data;
              if (snap.hasError) return Text('Play a song first to adjust the equalizer.', style: inter(14, color: muted));
              if (p == null) return const SizedBox(height: 120);
              return Column(
                spacing: 4,
                children: [
                  for (final b in p.bands)
                    StreamBuilder<double>(
                      stream: b.gainStream,
                      builder: (context, g) => Row(
                        children: [
                          SizedBox(
                            width: 64,
                            child: Text(_hz(b.centerFrequency), style: inter(13, color: muted)),
                          ),
                          Expanded(
                            child: Slider(
                              value: (g.data ?? b.gain).clamp(p.minDecibels, p.maxDecibels),
                              min: p.minDecibels,
                              max: p.maxDecibels,
                              activeColor: app.accent,
                              inactiveColor: dim,
                              onChanged: app.eq.enabled ? b.setGain : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  TextButton(
                    onPressed: () {
                      for (final b in p.bands) {
                        b.setGain(0);
                      }
                      app.setEq(false);
                    },
                    style: TextButton.styleFrom(foregroundColor: app.accent),
                    child: const Text('Reset to flat'),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}

String _hz(double f) => f >= 1000 ? '${(f / 1000).toStringAsFixed(f >= 10000 ? 0 : 1)} kHz' : '${f.round()} Hz';
