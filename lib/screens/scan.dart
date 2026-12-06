import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../state.dart';
import '../ui.dart';

/// Screen 1: scans MediaStore, animates the count, lets the user pick folders.
class ScanScreen extends StatefulWidget {
  final bool onboarding;
  const ScanScreen({super.key, this.onboarding = false});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with SingleTickerProviderStateMixin {
  late final anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    _scan();
  }

  Future<void> _scan() async {
    anim.value = 0;
    await app.scan();
    if (mounted) anim.forward();
  }

  @override
  void dispose() {
    anim.dispose();
    super.dispose();
  }

  void _done() => widget.onboarding ? app.finishOnboarding() : Navigator.pop(context);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListenableBuilder(
      listenable: Listenable.merge([app, anim]),
      builder: (context, _) {
        final accent = app.accent;
        final t = Curves.easeOut.transform(anim.value);
        final all = app.foundCount;
        final folders = app.folderCounts;
        final reading = all == 0 ? '' : app.songsForProgress(t);
        return Padding(
          padding: EdgeInsets.fromLTRB(20, topPad(context), 20, 24 + MediaQuery.paddingOf(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 22,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (!widget.onboarding)
                        Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: RoundButton(
                            label: 'Back',
                            onTap: () => Navigator.pop(context),
                            size: 36,
                            child: const Icon(Icons.chevron_left, size: 22),
                          ),
                        ),
                      Text('PULSE', style: grotesk(13, color: accent, ls: 0.16)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(t < 1 || app.scanning ? 'Scanning your music' : 'Your music is ready', style: grotesk(32, height: 1.1)),
                  const SizedBox(height: 8),
                  Text(
                    'Pulse looks for audio files on this phone. Nothing leaves your device.',
                    style: inter(15, color: muted, height: 1.45),
                  ),
                ],
              ),
              SizedBox(
                height: 200,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(size: const Size.square(200), painter: _Ring(accent, app.permissionDenied ? 0 : t)),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_thousands((all * t).round()), style: grotesk(40, ls: 0)),
                        Text('tracks found · ${(t * 100).round()}%', style: inter(13, color: muted)),
                      ],
                    ),
                  ],
                ),
              ),
              if (app.permissionDenied)
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      Text('Pulse needs access to your audio files to build your library.', style: inter(14, w: FontWeight.w500)),
                      Row(
                        spacing: 10,
                        children: [
                          Expanded(
                            child: Pill('Allow access', height: 44, color: accent, onTap: _scan),
                          ),
                          Expanded(
                            child: Pill('Open settings', height: 44, color: surface2, fg: Colors.white, onTap: openAppSettings),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              else
                _Card(
                  child: Row(
                    spacing: 12,
                    children: [
                      Bars(color: accent, heights: const [12, 20, 8]),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t < 1 ? 'Reading' : 'Done', style: inter(12, color: muted)),
                            Text(
                              t < 1 ? reading : '$all files in ${folders.length} folders',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: inter(14, w: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(padding: const EdgeInsets.only(bottom: 6), child: SectionLabel('FOLDERS TO INCLUDE')),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          for (final f in folders.entries)
                            InkWell(
                              onTap: () => app.toggleFolder(f.key),
                              child: Container(
                                height: 52,
                                decoration: const BoxDecoration(
                                  border: Border(bottom: BorderSide(color: line)),
                                ),
                                child: Row(
                                  spacing: 14,
                                  children: [
                                    SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: Checkbox(
                                        value: !app.excluded.contains(f.key),
                                        onChanged: (_) => app.toggleFolder(f.key),
                                        activeColor: accent,
                                        checkColor: bg,
                                        side: const BorderSide(color: muted, width: 1.5),
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        f.key,
                                        overflow: TextOverflow.ellipsis,
                                        style: inter(15, w: FontWeight.w500),
                                      ),
                                    ),
                                    Text('${_thousands(f.value)} ${f.value == 1 ? 'file' : 'files'}', style: inter(13, color: muted)),
                                  ],
                                ),
                              ),
                            ),
                          if (folders.isEmpty && !app.scanning && !app.permissionDenied)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Text('No audio files found on this phone yet.', style: inter(15, color: muted)),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Pill(
                widget.onboarding ? 'Start listening' : 'Done',
                height: 56,
                color: accent,
                onTap: app.permissionDenied || app.scanning ? null : _done,
              ),
            ],
          ),
        );
      },
    ),
  );
}

String _thousands(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(18)),
    child: child,
  );
}

class _Ring extends CustomPainter {
  final Color color;
  final double t;
  _Ring(this.color, this.t);

  @override
  void paint(Canvas c, Size s) {
    final rect = Rect.fromCircle(center: s.center(Offset.zero), radius: 88);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    c.drawArc(rect, 0, 2 * pi, false, p..color = const Color(0xFF242424));
    if (t > 0) c.drawArc(rect, -pi / 2, 2 * pi * t, false, p..color = color);
  }

  @override
  bool shouldRepaint(_Ring o) => o.t != t || o.color != color;
}
