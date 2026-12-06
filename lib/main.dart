import 'package:flutter/services.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/library.dart';
import 'screens/player.dart';
import 'screens/scan.dart';
import 'screens/search.dart';
import 'screens/settings.dart';
import 'state.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.pulse.music.playback',
    androidNotificationChannelName: 'Playback',
    androidNotificationOngoing: true,
    androidNotificationIcon: 'drawable/ic_stat_pulse',
  );
  SystemChrome.setSystemUIOverlayStyle(_overlay);
  await app.init();
  runApp(const PulseApp());
}

const _overlay = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: bg,
  systemNavigationBarIconBrightness: Brightness.light,
);

class PulseApp extends StatelessWidget {
  const PulseApp({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) => MaterialApp(
      title: 'Pulse',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'Inter',
        scaffoldBackgroundColor: bg,
        canvasColor: bg,
        colorScheme: ColorScheme.dark(primary: app.accent, onPrimary: bg, surface: bg, secondary: app.accent),
        splashFactory: InkSparkle.splashFactory,
        snackBarTheme: SnackBarThemeData(
          backgroundColor: surface2,
          contentTextStyle: inter(14, color: Colors.white),
          behavior: SnackBarBehavior.floating,
        ),
      ),
      // Light status bar everywhere except screens that declare their own (Lyrics).
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(value: _overlay, child: child!),
      home: app.onboarded ? const Shell() : const ScanScreen(onboarding: true),
    ),
  );
}

/// Library / Search / Settings with the mini player and bottom nav.
class Shell extends StatelessWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final tab = app.shellTab;
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          app.shellTab = 0;
          app.notify();
        }
      },
      child: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: IndexedStack(index: tab, children: const [LibraryScreen(), SearchScreen(), SettingsScreen()]),
            ),
            if (tab != 2 && app.current != null) MiniPlayer(),
            _Nav(tab),
          ],
        ),
      ),
    );
  }
}

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final s = app.current!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Material(
        color: surface2,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => openNowPlaying(context),
          child: SizedBox(
            height: 62,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                spacing: 12,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(color: app.accent, borderRadius: BorderRadius.circular(12)),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: inter(14, w: FontWeight.w600),
                        ),
                        Text(
                          s.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: inter(12, color: muted),
                        ),
                      ],
                    ),
                  ),
                  RoundButton(
                    label: app.player.playing ? 'Pause' : 'Play',
                    color: Colors.white,
                    fg: bg,
                    onTap: app.togglePlay,
                    child: Icon(app.player.playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 24),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Nav extends StatelessWidget {
  final int tab;
  const _Nav(this.tab);

  static const items = [('Library', Icons.library_music_outlined), ('Search', Icons.search), ('Settings', Icons.tune)];

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.only(top: 10, bottom: MediaQuery.paddingOf(context).bottom),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: line)),
    ),
    child: SizedBox(
      height: 66,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (var i = 0; i < items.length; i++)
            Semantics(
              selected: i == tab,
              button: true,
              child: InkResponse(
                onTap: () {
                  app.shellTab = i;
                  app.notify();
                },
                child: SizedBox(
                  width: 80,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Icon(items[i].$2, size: 24, color: i == tab ? app.accent : muted),
                      Text(
                        items[i].$1,
                        style: inter(11, w: FontWeight.w600, color: i == tab ? app.accent : muted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
